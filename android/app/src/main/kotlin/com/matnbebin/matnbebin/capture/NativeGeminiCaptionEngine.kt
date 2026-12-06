package com.matnbebin.matnbebin.capture

import android.util.Base64
import com.matnbebin.matnbebin.bridge.NativeEventBus
import com.matnbebin.matnbebin.overlay.SubtitleOverlayManager
import okhttp3.ConnectionPool
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONArray
import org.json.JSONObject
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

data class NativeCaptionConfig(
    val sourceMode: String,
    val preferredLanguageCode: String?,
    val apiKey: String,
    val endpointUrl: String,
    val speechModel: String,
    val translationModel: String,
    val targetLanguageCode: String,
    val outputMode: String,
    val qualityTier: String,
    val translationStyle: String,
    val censorProfanity: Boolean,
    val maxLines: Int,
)

/**
 * Maintains a readable multi-word rolling subtitle window (2 or 3 lines) instead of
 * wiping the screen every 2-3 words. Appends incoming partial/final words cleanly and
 * slides at sentence/phrase boundaries only when overflowing or after a true reading pause.
 */
internal class RollingCaptionBuffer(
    private val maxLines: Int,
) {
    private val settledHistory = StringBuilder()
    private var partialTurn = ""
    private var speculativeInterim = ""
    private var visibleViewport = ""
    private var lastActivityAtMs = 0L
    private var lastVoiceGapAtMs = 0L

    @Synchronized
    fun recentContextWords(maxWords: Int = 14): String {
        val full = combinedRaw()
        if (full.isEmpty()) return ""
        val words = full.split(' ')
        if (words.size <= maxWords) return full
        return words.subList(words.size - maxWords, words.size).joinToString(" ")
    }

    @Synchronized
    fun onSilenceGapIfLong(silenceDurationMs: Long) {
        if (silenceDurationMs >= READING_PAUSE_RESET_MS && visibleViewport.isNotEmpty()) {
            // Mark that the user had time to read; actual wipe waits until the NEXT spoken words start
            // so the finished sentence remains readable during silence.
            lastVoiceGapAtMs = System.currentTimeMillis()
        }
    }

    @Synchronized
    fun updateLiveTurn(
        text: String,
        isFinal: Boolean,
        isSpeculativeInterim: Boolean = false,
        nowMs: Long = System.currentTimeMillis(),
    ): String {
        val clean = normalizeSpaces(text)
        if (clean.isEmpty()) return ""

        maybeResetAfterReadingPause(nowMs)

        val currentFull = combinedRaw()
        val lowerIncoming = clean.lowercase()
        val lowerCurrent = currentFull.lowercase()

        // Detect whether server sent a cumulative session buffer (SMART mode) vs turn-local text.
        val isCumulativeFromHistory = settledHistory.isNotEmpty() &&
            (lowerIncoming.startsWith(lowerCurrent.take(min(lowerCurrent.length, 18))) ||
                (clean.length > settledHistory.length &&
                    lowerIncoming.startsWith(
                        settledHistory.toString().trim().lowercase().take(min(settledHistory.length, 18)),
                    )))

        if (isCumulativeFromHistory) {
            settledHistory.clear()
            settledHistory.append(clean)
            partialTurn = ""
            speculativeInterim = ""
        } else if (isSpeculativeInterim) {
            val existingTail = settledHistory.toString().trim()
            speculativeInterim = if (existingTail.isNotEmpty()) {
                trimWordOverlap(existingTail, clean, minOverlap = 2)
            } else {
                clean
            }
        } else {
            speculativeInterim = ""
            val existingTail = settledHistory.toString().trim()
            val dedupedIncoming = if (existingTail.isNotEmpty()) {
                trimWordOverlap(existingTail, clean, minOverlap = 2)
            } else {
                clean
            }
            val mergedTurn = when {
                partialTurn.isEmpty() -> dedupedIncoming
                dedupedIncoming.lowercase().startsWith(partialTurn.lowercase()) -> dedupedIncoming
                else -> "$partialTurn $dedupedIncoming".trim()
            }
            if (isFinal) {
                if (mergedTurn.isNotEmpty()) {
                    appendWords(settledHistory, mergedTurn)
                }
                partialTurn = ""
            } else {
                partialTurn = mergedTurn
            }
        }

        trimBoundedHistory()
        lastActivityAtMs = nowMs
        visibleViewport = formatViewport(combinedRaw())
        return visibleViewport
    }

    @Synchronized
    fun appendChunk(
        chunkText: String,
        resyncedJump: Boolean,
        nowMs: Long = System.currentTimeMillis(),
    ): String {
        val clean = normalizeSpaces(chunkText)
        if (clean.isEmpty()) return ""

        val pausedBeforeUtterance = maybeResetAfterReadingPause(nowMs)

        val existing = combinedRaw()
        if (existing.isEmpty() || pausedBeforeUtterance) {
            settledHistory.clear()
            settledHistory.append(clean)
            partialTurn = ""
            speculativeInterim = ""
        } else if (resyncedJump) {
            // Speaker jumped ahead past lag: separate cleanly rather than forcing fake overlap.
            val cleaned = clean.removePrefix("...").trim()
            if (cleaned.isNotEmpty()) {
                if (!existing.endsWith("...") && !existing.endsWith("…")) {
                    settledHistory.append(" … ")
                } else {
                    settledHistory.append(' ')
                }
                settledHistory.append(cleaned)
            }
            partialTurn = ""
            speculativeInterim = ""
        } else {
            val delta = trimWordOverlap(existing, clean, minOverlap = 1)
            if (delta.isEmpty()) return ""
            appendWords(settledHistory, delta)
            partialTurn = ""
            speculativeInterim = ""
        }

        trimBoundedHistory()
        lastActivityAtMs = nowMs
        visibleViewport = formatViewport(combinedRaw())
        return visibleViewport
    }

    @Synchronized
    fun clear() {
        settledHistory.clear()
        partialTurn = ""
        speculativeInterim = ""
        visibleViewport = ""
        lastActivityAtMs = 0L
        lastVoiceGapAtMs = 0L
    }

    private fun maybeResetAfterReadingPause(nowMs: Long): Boolean {
        val shouldReset = (lastVoiceGapAtMs > 0L && lastActivityAtMs > 0L && nowMs - lastActivityAtMs >= READING_PAUSE_RESET_MS) ||
            (lastActivityAtMs > 0L && nowMs - lastActivityAtMs >= HARD_IDLE_RESET_MS)
        if (shouldReset && visibleViewport.length >= 16) {
            settledHistory.clear()
            partialTurn = ""
            speculativeInterim = ""
            lastVoiceGapAtMs = 0L
            return true
        }
        lastVoiceGapAtMs = 0L
        return false
    }

    private fun combinedRaw(): String {
        val base = settledHistory.toString().trim()
        val tail = partialTurn.trim().ifEmpty { speculativeInterim.trim() }
        return when {
            base.isEmpty() -> tail
            tail.isEmpty() -> base
            else -> "$base $tail"
        }
    }

    private fun appendWords(sb: StringBuilder, extra: String) {
        val trimmed = extra.trim()
        if (trimmed.isEmpty()) return
        if (sb.isNotEmpty() && !sb.endsWith(" ")) {
            sb.append(' ')
        }
        sb.append(trimmed)
    }

    private fun trimBoundedHistory() {
        // Keep up to ~480 trailing chars in settledHistory for context and SMART merge stability.
        if (settledHistory.length <= 480) return
        val cutFrom = settledHistory.length - 360
        val spaceIdx = settledHistory.indexOf(" ", cutFrom)
        val safeStart = if (spaceIdx in cutFrom..(cutFrom + 24)) spaceIdx + 1 else cutFrom
        settledHistory.delete(0, safeStart)
    }

    /**
     * Shapes text cleanly into a stable 2- or 3-line readable viewport.
     * Avoids character-by-character marquee jitter by advancing along sentence/clause/word steps.
     */
    private fun formatViewport(raw: String): String {
        val norm = normalizeSpaces(raw)
        if (norm.isEmpty()) return ""
        val budget = if (maxLines >= 3) 144 else 94
        if (norm.length <= budget) return norm

        // Target keeping ~82% of budget after a clean drop so the top line holds steady
        // while the next several words stream smoothly onto the bottom line.
        val minKeep = (budget * 0.72).roundToInt()
        val excessEnd = (norm.length - minKeep).coerceIn(1, norm.length - 1)
        val searchFloor = (norm.length - budget).coerceAtLeast(0)

        // 1. Prefer breaking cleanly right after a sentence/clause mark inside [searchFloor..excessEnd].
        var bestBreak = -1
        for (i in excessEnd downTo searchFloor) {
            val ch = norm[i]
            if (ch == '.' || ch == '؟' || ch == '?' || ch == '!' || ch == '؛' || ch == '…' || ch == '،') {
                if (i + 1 < norm.length && norm[i + 1] == ' ') {
                    bestBreak = i + 2
                    break
                }
            }
        }
        if (bestBreak > searchFloor && (norm.length - bestBreak) in 18..budget) {
            return norm.substring(bestBreak).trim()
        }

        // 2. Fallback: advance cleanly at a space boundary in the target step window.
        val targetStart = (norm.length - (budget * 0.84).roundToInt()).coerceAtLeast(searchFloor)
        val nextSpace = norm.indexOf(' ', targetStart)
        val startIdx = if (nextSpace in targetStart until norm.length - 10) nextSpace + 1 else targetStart
        val slice = norm.substring(startIdx).trim()
        return if (startIdx > 0 && !slice.startsWith("…")) "… $slice" else slice
    }

    private fun trimWordOverlap(previous: String, current: String, minOverlap: Int): String {
        val prevWords = previous.split(' ').filter { it.isNotEmpty() }
        val currWords = current.split(' ').filter { it.isNotEmpty() }
        if (prevWords.isEmpty() || currWords.isEmpty()) return current
        val maxOverlap = min(min(prevWords.size, currWords.size), 12)
        for (overlap in maxOverlap downTo max(minOverlap, 1)) {
            if (overlap == 1 && prevWords.last().length < 2) continue
            val prevSuffix = prevWords.subList(prevWords.size - overlap, prevWords.size)
                .joinToString(" ").lowercase()
            val currPrefix = currWords.subList(0, overlap)
                .joinToString(" ").lowercase()
            if (prevSuffix == currPrefix) {
                return currWords.subList(overlap, currWords.size).joinToString(" ").trim()
            }
        }
        return current
    }

    private fun normalizeSpaces(input: String): String =
        input.replace(Regex("\\s+"), " ").trim()

    companion object {
        private const val READING_PAUSE_RESET_MS = 3200L
        private const val HARD_IDLE_RESET_MS = 5200L
    }
}

/**
 * Dual-tier native Android speech-to-subtitle engine running inside [SubtitleForegroundService]:
 *
 * 1. Primary (Live WebSocket `BidiGenerateContent` -> `gemini-3.5-transcribe-live`):
 *    Continuous 16 kHz PCM16 streaming directly to Google's flagship Persian/multilingual ASR model
 *    with `interimInputTranscription` + `inputTranscription`, plus automatic stale-queue catch-up
 *    and asynchronous sentence translation only when requested in settings.
 * 2. Fallback (Context-Rich 16 kHz Live-Head REST / SSE):
 *    Probes available ASR/Flash models (`gemini-3.5-transcribe` -> `gemini-3.8-flash` ->
 *    `gemini-3.6-flash` -> `gemini-3.5-flash-lite`), uses 1.5-2.3s overlapping 16 kHz windows
 *    (preserving Persian consonants), passes previous words as context, and always slices from
 *    the newest live audio tail so lag never replays old speech.
 */
class NativeGeminiCaptionEngine(
    private val config: NativeCaptionConfig,
    private val overlayManager: SubtitleOverlayManager,
) {
    private val wsClient = OkHttpClient.Builder()
        .connectionPool(ConnectionPool(3, 5, TimeUnit.MINUTES))
        .connectTimeout(10, TimeUnit.SECONDS)
        .readTimeout(0, TimeUnit.MILLISECONDS)
        .writeTimeout(10, TimeUnit.SECONDS)
        .pingInterval(20, TimeUnit.SECONDS)
        .build()

    private val restClient = OkHttpClient.Builder()
        .connectionPool(ConnectionPool(4, 5, TimeUnit.MINUTES))
        .connectTimeout(7, TimeUnit.SECONDS)
        .writeTimeout(7, TimeUnit.SECONDS)
        .readTimeout(9, TimeUnit.SECONDS)
        .callTimeout(9, TimeUnit.SECONDS)
        .build()

    private val ioExecutor = Executors.newFixedThreadPool(3)

    private val closed = AtomicBoolean(false)
    private val paused = AtomicBoolean(false)
    private val modelProbeDone = AtomicBoolean(false)

    // --- Live WebSocket state ---
    private val wsLock = Any()
    @Volatile
    private var liveSocket: WebSocket? = null
    @Volatile
    private var liveSetupComplete = false
    @Volatile
    private var liveConnecting = false
    @Volatile
    private var liveDisabledForSession = false
    @Volatile
    private var liveSetupAttemptMinimal = false
    @Volatile
    private var liveTranscriptEverReceived = false
    @Volatile
    private var liveOpenedAtMs = 0L
    @Volatile
    private var liveActiveSpeechSinceMs = 0L
    @Volatile
    private var liveLastTranscriptAtMs = 0L
    private val preSetupFrames = ArrayList<ByteArray>(8)
    private var preSetupBytes = 0
    private var liveSilenceEndSent = true
    private var liveHadSpeechLastFrame = false

    // --- Tier 2 REST live-head ring buffer state ---
    @Volatile
    private var resolvedRestModel: String = initialRestModel()
    private val pcmLock = Any()
    private val preRollFrames = ArrayList<ByteArray>(3)
    private val liveRingBuffer = ArrayList<Byte>(MAX_LIVE_RING_BYTES + 4096)
    private var pendingNewSpeechBytes = 0
    private var liveTailEndMs = 0L
    private var lastDispatchedEndMs = 0L
    private var lastProcessedEndMs = 0L
    private var lastSpeechDetectedAtMs = System.currentTimeMillis()
    private var restWorkerRunning = false
    private var restSequenceCounter = 0

    // --- Rolling subtitle windows & async optional translation ---
    private val displayLock = Any()
    private val originalRoller = RollingCaptionBuffer(config.maxLines)
    private val translatedRoller = RollingCaptionBuffer(config.maxLines)
    private var lastDisplayedOrig = ""
    private var lastDisplayedTrans = ""
    private var lastTranslationDispatchAtMs = 0L
    private var lastTranslatedSourceSnapshot = ""
    private var lastTranslationReqSeq = 0
    private var latestAppliedTranslationSeq = 0

    @Volatile
    private var lastErrorReportedAtMs = 0L

    // VAD state (calibrated identically to EnergyVadDetector).
    private var noiseFloor = if (config.sourceMode == "systemPlayback") 3.0 else 95.0
    private val maxNoiseFloor = if (config.sourceMode == "systemPlayback") 35.0 else 550.0
    private val minAbsoluteRms = if (config.sourceMode == "systemPlayback") 4.5 else 115.0
    private val speechMarginFactor = if (config.sourceMode == "systemPlayback") 1.6 else 1.9
    private val hangoverFramesMax = if (config.sourceMode == "systemPlayback") 7 else 5
    private var hangoverRemaining = 0

    fun start() {
        ioExecutor.execute {
            if (closed.get()) return@execute
            probeModelCatalogQuietly(force = false)
            if (!closed.get() && shouldAttemptLiveWebSocket()) {
                connectLiveWebSocket()
            }
        }
    }

    fun setPaused(isPaused: Boolean) {
        paused.set(isPaused)
        if (isPaused) {
            synchronized(pcmLock) {
                preRollFrames.clear()
                liveRingBuffer.clear()
                pendingNewSpeechBytes = 0
            }
            if (liveSetupComplete) {
                sendAudioStreamEnd()
            }
        } else {
            lastSpeechDetectedAtMs = System.currentTimeMillis()
            liveActiveSpeechSinceMs = 0L
        }
    }

    fun stop() {
        if (closed.getAndSet(true)) return
        closeLiveSocket()
        synchronized(pcmLock) {
            preRollFrames.clear()
            liveRingBuffer.clear()
            pendingNewSpeechBytes = 0
        }
        originalRoller.clear()
        translatedRoller.clear()
        ioExecutor.shutdownNow()
    }

    fun onPcmFrame(pcmBytes: ByteArray) {
        if (closed.get() || paused.get() || pcmBytes.size < 2) return

        val now = System.currentTimeMillis()
        val (hasSpeech, isAllZero) = evaluateVad(pcmBytes)
        if (isAllZero && !liveHadSpeechLastFrame) {
            originalRoller.onSilenceGapIfLong(now - lastSpeechDetectedAtMs)
            return
        }

        val normalized = if (isAllZero) pcmBytes else normalizePcm16Agc(pcmBytes)

        // Primary path: Continuous 16 kHz WebSocket Live streaming (gemini-3.5-transcribe-live)
        if (!liveDisabledForSession && shouldAttemptLiveWebSocket()) {
            if (liveSocket == null && !liveConnecting && !liveDisabledForSession) {
                ioExecutor.execute {
                    if (!closed.get() && !paused.get()) connectLiveWebSocket()
                }
            }
            handleFrameForLiveWebSocket(pcmBytes, normalized, hasSpeech, isAllZero, now)
            // Also mirror active speech into the rolling REST tail in case Live WS drops or stalls.
            if (!liveSetupComplete) {
                enqueueFrameForRestLiveHead(pcmBytes, normalized, hasSpeech, now)
            }
            return
        }

        // Fallback path: Context-rich 16 kHz Live-Head REST / SSE
        enqueueFrameForRestLiveHead(pcmBytes, normalized, hasSpeech, now)
    }

    // =========================================================================
    // Tier 1: Gemini Live WebSocket (`BidiGenerateContent` / fa-IR STT)
    // =========================================================================

    private fun shouldAttemptLiveWebSocket(): Boolean {
        val base = config.endpointUrl.trim().lowercase()
        val model = config.speechModel.trim().lowercase()
        return base.contains("generativelanguage.googleapis.com") &&
            (model.isEmpty() || model.contains("live") || model.contains("transcribe"))
    }

    private fun connectLiveWebSocket(minimalFallback: Boolean = liveSetupAttemptMinimal) {
        synchronized(wsLock) {
            if (closed.get() || liveDisabledForSession || liveConnecting || liveSocket != null) return
            liveConnecting = true
        }
        val cleanHost = try {
            java.net.URI(config.endpointUrl.trim()).host ?: "generativelanguage.googleapis.com"
        } catch (_: Throwable) {
            "generativelanguage.googleapis.com"
        }
        val liveModelId = config.speechModel.trim().let {
            if (it.contains("live")) it else "gemini-3.5-transcribe-live"
        }
        val wssUrl =
            "wss://$cleanHost/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=${config.apiKey.trim()}"
        val req = Request.Builder().url(wssUrl).build()

        liveSetupComplete = false
        liveTranscriptEverReceived = false
        liveOpenedAtMs = System.currentTimeMillis()
        liveLastTranscriptAtMs = 0L
        liveActiveSpeechSinceMs = 0L

        val listener = object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                synchronized(wsLock) {
                    liveConnecting = false
                    liveSocket = webSocket
                    liveOpenedAtMs = System.currentTimeMillis()
                }
                val setupJson = buildLiveSetupJson(liveModelId, minimal = minimalFallback)
                webSocket.send(setupJson.toString())
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                handleLiveServerMessage(webSocket, text)
            }

            override fun onMessage(webSocket: WebSocket, bytes: okio.ByteString) {
                handleLiveServerMessage(webSocket, bytes.utf8())
            }

            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                webSocket.close(1000, null)
            }

            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                handleLiveDisconnect(webSocket, reason, isError = false, statusCode = code)
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                val msg = "${response?.code ?: ""} ${t.message ?: t.javaClass.simpleName}".trim()
                handleLiveDisconnect(webSocket, msg, isError = true, statusCode = response?.code ?: 0)
            }
        }

        wsClient.newWebSocket(req, listener)
    }

    private fun buildLiveSetupJson(modelId: String, minimal: Boolean): JSONObject {
        val modelName = if (modelId.startsWith("models/")) modelId else "models/$modelId"
        val bcp47 = toBcp47Hint(config.preferredLanguageCode)

        val txCfg = JSONObject()
        if (bcp47 != null) {
            txCfg.put("languageCodes", JSONArray().put(bcp47))
        }
        if (!minimal) {
            txCfg.put("mode", "VERBATIM")
        }

        val setupBody = JSONObject().apply {
            put("model", modelName)
            put(
                "generationConfig",
                JSONObject().put("responseModalities", JSONArray().put("TEXT")),
            )
            put("inputAudioTranscription", txCfg)
            if (!minimal) {
                put(
                    "realtimeInputConfig",
                    JSONObject().put(
                        "automaticActivityDetection",
                        JSONObject().apply {
                            put("disabled", false)
                            put("startOfSpeechSensitivity", "START_SENSITIVITY_HIGH")
                            put("endOfSpeechSensitivity", "END_SENSITIVITY_HIGH")
                            put("prefixPaddingMs", 120)
                            put("silenceDurationMs", 520)
                        },
                    ),
                )
            }
        }
        return JSONObject().put("setup", setupBody)
    }

    private fun handleLiveServerMessage(ws: WebSocket, rawJson: String) {
        if (closed.get() || paused.get()) return
        try {
            val payload = JSONObject(rawJson)
            if (payload.has("setupComplete")) {
                val buffered: List<ByteArray>
                synchronized(wsLock) {
                    if (liveSocket !== ws) return
                    liveSetupComplete = true
                    buffered = preSetupFrames.toList()
                    preSetupFrames.clear()
                    preSetupBytes = 0
                }
                for (frame in buffered) {
                    sendPcmFrameOverWs(ws, frame)
                }
                return
            }

            if (payload.has("error")) {
                val errObj = payload.opt("error")?.toString().orEmpty()
                handleLiveDisconnect(ws, errObj, isError = true, statusCode = 400)
                return
            }

            val serverContent = payload.optJSONObject("serverContent")
            val interimObj = serverContent?.optJSONObject("interimInputTranscription")
                ?: payload.optJSONObject("interimInputTranscription")
            val finalObj = serverContent?.optJSONObject("inputTranscription")
                ?: payload.optJSONObject("inputTranscription")
            val turnComplete = serverContent?.optBoolean("turnComplete", false) == true

            val interimText = interimObj?.optString("text", "")?.trim().orEmpty()
            val txText = finalObj?.optString("text", "")?.trim().orEmpty()
            val txFinished = (finalObj?.optBoolean("finished", false) == true) || turnComplete

            val incomingText = when {
                txText.isNotEmpty() -> txText
                interimText.isNotEmpty() -> interimText
                else -> ""
            }
            val treatAsFinal = txText.isNotEmpty() && (txFinished || interimText.isEmpty())

            if (incomingText.isNotEmpty()) {
                liveTranscriptEverReceived = true
                liveLastTranscriptAtMs = System.currentTimeMillis()
                val clean = sanitizePlainTranscript(incomingText)
                if (clean.isNotEmpty()) {
                    val isSpeculative = txText.isEmpty() && interimText.isNotEmpty()
                    val rolledOrig = originalRoller.updateLiveTurn(
                        clean,
                        isFinal = treatAsFinal,
                        isSpeculativeInterim = isSpeculative,
                    )
                    if (rolledOrig.isNotEmpty()) {
                        emitRolledSubtitle(
                            rolledOrig = rolledOrig,
                            isFinalTurn = treatAsFinal,
                            rawDeltaOrTurn = clean,
                        )
                    }
                }
            } else if (txFinished) {
                liveLastTranscriptAtMs = System.currentTimeMillis()
            }
        } catch (_: Throwable) {
            // Ignore benign keepalive frames safely.
        }
    }

    private fun handleLiveDisconnect(
        ws: WebSocket,
        reason: String,
        isError: Boolean,
        statusCode: Int,
    ) {
        val elapsedSinceOpen = System.currentTimeMillis() - liveOpenedAtMs
        var retryMinimal = false
        var switchToRest = false

        synchronized(wsLock) {
            if (liveSocket !== ws && liveConnecting) {
                liveConnecting = false
            } else if (liveSocket === ws) {
                liveSocket = null
            } else {
                return
            }
            val wasReady = liveSetupComplete
            liveSetupComplete = false
            preSetupFrames.clear()
            preSetupBytes = 0

            val lower = reason.lowercase()
            if (statusCode == 401 || statusCode == 403 || lower.contains("api key not valid") || lower.contains("permission")) {
                liveDisabledForSession = true
                reportErrorOnce("api_auth", "Live API auth failed: ${reason.take(120)}")
                return
            }

            // If setup rejected before ever getting ready, try minimal setup once, then fall back cleanly to REST.
            if (!wasReady && !liveSetupAttemptMinimal) {
                liveSetupAttemptMinimal = true
                retryMinimal = true
            } else if (!liveTranscriptEverReceived &&
                elapsedSinceOpen < 4500L &&
                (isError || statusCode in listOf(400, 404, 1002, 1003, 1007, 1008))
            ) {
                liveDisabledForSession = true
                switchToRest = true
            }
        }

        if (closed.get()) return
        if (retryMinimal) {
            ioExecutor.execute { connectLiveWebSocket(minimalFallback = true) }
        } else if (switchToRest) {
            ioExecutor.execute {
                probeModelCatalogQuietly(force = true)
                scheduleRestWorkerIfNeeded()
            }
        } else if (!liveDisabledForSession) {
            // Transient network drop: reconnect fresh on Live WebSocket (never replaying old audio!).
            ioExecutor.execute {
                if (!closed.get() && !paused.get()) connectLiveWebSocket()
            }
        }
    }

    private fun handleFrameForLiveWebSocket(
        rawFrame: ByteArray,
        normalizedFrame: ByteArray,
        hasSpeech: Boolean,
        isAllZero: Boolean,
        nowMs: Long,
    ) {
        if (hasSpeech) {
            lastSpeechDetectedAtMs = nowMs
            liveSilenceEndSent = false
            if (liveActiveSpeechSinceMs == 0L) liveActiveSpeechSinceMs = nowMs

            if (!liveHadSpeechLastFrame && preRollFrames.isNotEmpty()) {
                for (pre in preRollFrames) {
                    enqueueOrSendWs(normalizePcm16Agc(pre), nowMs)
                }
                preRollFrames.clear()
            }
            enqueueOrSendWs(normalizedFrame, nowMs)
            liveHadSpeechLastFrame = true

            // Watchdog: if continuous speech has streamed >5.5s with zero live response, recycle WS to jump to live head.
            val lastResp = max(liveOpenedAtMs, liveLastTranscriptAtMs)
            if (liveSetupComplete &&
                nowMs - liveActiveSpeechSinceMs >= 5500L &&
                nowMs - lastResp >= 5500L
            ) {
                recycleLiveSocketToLiveHead()
            }
        } else {
            preRollFrames.add(rawFrame)
            if (preRollFrames.size > 2) preRollFrames.removeAt(0)
            liveHadSpeechLastFrame = false

            val silenceMs = nowMs - lastSpeechDetectedAtMs
            originalRoller.onSilenceGapIfLong(silenceMs)

            if (silenceMs <= 720L && !isAllZero) {
                enqueueOrSendWs(normalizedFrame, nowMs)
            } else {
                liveActiveSpeechSinceMs = 0L
                if (!liveSilenceEndSent) {
                    liveSilenceEndSent = true
                    sendAudioStreamEnd()
                }
            }
        }
    }

    private fun enqueueOrSendWs(pcm: ByteArray, nowMs: Long) {
        val ws = liveSocket
        if (ws == null || !liveSetupComplete) {
            synchronized(wsLock) {
                preSetupFrames.add(pcm)
                preSetupBytes += pcm.size
                while (preSetupBytes > 25600 && preSetupFrames.isNotEmpty()) {
                    preSetupBytes -= preSetupFrames.removeAt(0).size
                }
            }
            return
        }

        // Catch-up guard: drop stale queued audio instead of falling behind the speaker!
        val qSize = ws.queueSize()
        if (qSize > 128000L) {
            recycleLiveSocketToLiveHead()
            return
        }
        if (qSize > 38400L) {
            // Network congested (>1.2s outbound queue): drop this frame so we don't drift further behind.
            return
        }
        sendPcmFrameOverWs(ws, pcm)
    }

    private fun sendPcmFrameOverWs(ws: WebSocket, pcm: ByteArray) {
        try {
            val frame = JSONObject().put(
                "realtimeInput",
                JSONObject().put(
                    "audio",
                    JSONObject().apply {
                        put("mimeType", "audio/pcm;rate=16000")
                        put("data", Base64.encodeToString(pcm, Base64.NO_WRAP))
                    },
                ),
            )
            ws.send(frame.toString())
        } catch (_: Throwable) {}
    }

    private fun sendAudioStreamEnd() {
        val ws = liveSocket ?: return
        if (!liveSetupComplete) return
        try {
            ws.send(
                JSONObject().put(
                    "realtimeInput",
                    JSONObject().put("audioStreamEnd", true),
                ).toString(),
            )
        } catch (_: Throwable) {}
    }

    private fun recycleLiveSocketToLiveHead() {
        closeLiveSocket()
        liveActiveSpeechSinceMs = System.currentTimeMillis()
        ioExecutor.execute {
            if (!closed.get() && !paused.get() && !liveDisabledForSession) {
                connectLiveWebSocket()
            }
        }
    }

    private fun closeLiveSocket() {
        synchronized(wsLock) {
            liveConnecting = false
            liveSetupComplete = false
            preSetupFrames.clear()
            preSetupBytes = 0
            try {
                liveSocket?.close(1000, "reset")
            } catch (_: Throwable) {}
            liveSocket = null
        }
    }

    // =========================================================================
    // Tier 2: Context-Rich 16 kHz Live-Head Ring-Buffer REST / SSE Engine
    // =========================================================================

    private fun enqueueFrameForRestLiveHead(
        rawFrame: ByteArray,
        normalizedFrame: ByteArray,
        hasSpeech: Boolean,
        nowMs: Long,
    ) {
        synchronized(pcmLock) {
            if (hasSpeech) {
                lastSpeechDetectedAtMs = nowMs
                if (liveRingBuffer.isEmpty() && preRollFrames.isNotEmpty()) {
                    for (pre in preRollFrames) {
                        val boosted = normalizePcm16Agc(pre)
                        for (b in boosted) liveRingBuffer.add(b)
                    }
                    preRollFrames.clear()
                }
                for (b in normalizedFrame) liveRingBuffer.add(b)
                pendingNewSpeechBytes += normalizedFrame.size
                liveTailEndMs = nowMs
            } else {
                val silenceMs = nowMs - lastSpeechDetectedAtMs
                originalRoller.onSilenceGapIfLong(silenceMs)
                if (silenceMs > 340L && pendingNewSpeechBytes == 0) {
                    preRollFrames.add(rawFrame)
                    if (preRollFrames.size > 2) preRollFrames.removeAt(0)
                    return
                }
                if (liveRingBuffer.isNotEmpty()) {
                    for (b in normalizedFrame) liveRingBuffer.add(b)
                    pendingNewSpeechBytes += normalizedFrame.size
                    liveTailEndMs = nowMs
                }
            }

            // Strictly bound ring buffer to latest 2.2s so stale old audio NEVER queues up!
            if (liveRingBuffer.size > MAX_LIVE_RING_BYTES) {
                val excess = liveRingBuffer.size - MAX_LIVE_RING_BYTES
                val aligned = excess - (excess % 2)
                if (aligned > 0) {
                    liveRingBuffer.subList(0, aligned).clear()
                    pendingNewSpeechBytes = min(pendingNewSpeechBytes, liveRingBuffer.size)
                }
            }
        }

        scheduleRestWorkerIfNeeded()
    }

    private fun scheduleRestWorkerIfNeeded() {
        val dispatchPayload: RestWorkItem?
        synchronized(pcmLock) {
            if (restWorkerRunning || closed.get() || paused.get()) return
            if (liveRingBuffer.size < MIN_UTTERANCE_FLUSH_BYTES) return

            val now = System.currentTimeMillis()
            val silenceMs = now - lastSpeechDetectedAtMs
            val stepBytes = when (config.qualityTier) {
                "balanced" -> 1400 * 32
                "accurate" -> 1700 * 32
                else -> 1150 * 32
            }
            val minStepForEnd = MIN_UTTERANCE_FLUSH_BYTES
            val enoughNewSpeech = pendingNewSpeechBytes >= stepBytes
            val utterancePauseReady = pendingNewSpeechBytes >= minStepForEnd && silenceMs >= 340L
            if (!enoughNewSpeech && !utterancePauseReady) return

            val windowBytes = when (config.qualityTier) {
                "balanced" -> 1950 * 32
                "accurate" -> 2200 * 32
                else -> 1650 * 32
            }
            val takeBytes = min(windowBytes, liveRingBuffer.size)
            val startIdx = liveRingBuffer.size - takeBytes
            val slice = ByteArray(takeBytes)
            for (i in 0 until takeBytes) {
                slice[i] = liveRingBuffer[startIdx + i]
            }

            val windowDurationMs = (takeBytes / 32).toLong()
            val chunkEndMs = if (liveTailEndMs > 0L) liveTailEndMs else now
            val chunkStartMs = chunkEndMs - windowDurationMs
            val jumpedPastLag = lastProcessedEndMs > 0L && (chunkStartMs - lastProcessedEndMs) > 1300L

            pendingNewSpeechBytes = 0
            lastDispatchedEndMs = chunkEndMs
            restWorkerRunning = true
            dispatchPayload = RestWorkItem(
                pcm16kBytes = slice,
                seq = ++restSequenceCounter,
                chunkEndMs = chunkEndMs,
                resyncedJump = jumpedPastLag,
            )
        }

        val item = dispatchPayload ?: return
        ioExecutor.execute {
            try {
                executeRestWorkItem(item)
            } finally {
                synchronized(pcmLock) {
                    restWorkerRunning = false
                }
                // Immediately check whether fresh audio accumulated while AI was running;
                // if so, slice from the LIVE head right now!
                scheduleRestWorkerIfNeeded()
            }
        }
    }

    private data class RestWorkItem(
        val pcm16kBytes: ByteArray,
        val seq: Int,
        val chunkEndMs: Long,
        val resyncedJump: Boolean,
    )

    private fun executeRestWorkItem(item: RestWorkItem) {
        if (closed.get() || paused.get()) return
        val base = config.endpointUrl.trim().trimEnd('/')
        val wavBytes = encodePcm16MonoWav(item.pcm16kBytes, 16000)
        val b64Audio = Base64.encodeToString(wavBytes, Base64.NO_WRAP)

        val needsTranslation = config.outputMode != "original" &&
            !config.targetLanguageCode.equals(config.preferredLanguageCode ?: "auto", ignoreCase = true)

        val model = resolvedRestModel
        val isTranscribeModel = model.contains("transcribe")
        val usePlainTextSse = !needsTranslation && !isTranscribeModel

        var retryWithoutThinking = false
        if (usePlainTextSse) {
            val sseOutcome = executePlainTextSse(base, model, b64Audio, item)
            if (sseOutcome.succeeded) {
                lastProcessedEndMs = item.chunkEndMs
                return
            }
            retryWithoutThinking = sseOutcome.shouldRetryWithoutThinking
            if (sseOutcome.notFound) {
                probeModelCatalogQuietly(force = true)
            }
        }

        var fallbackModel = resolvedRestModel
        var ok = executeUnaryRest(
            base = base,
            model = fallbackModel,
            b64Audio = b64Audio,
            item = item,
            needsTranslation = needsTranslation && !fallbackModel.contains("transcribe"),
            includeThinking = !retryWithoutThinking && !fallbackModel.contains("lite") && !fallbackModel.contains("transcribe"),
            includePromptText = !fallbackModel.contains("transcribe"),
        )
        // If dedicated REST transcribe model isn't supported on :generateContent for this key,
        // transparently fall back on the spot to Flash without losing this spoken chunk.
        if (!ok && fallbackModel.contains("transcribe")) {
            resolvedRestModel = "gemini-3.8-flash"
            probeModelCatalogQuietly(force = true)
            fallbackModel = resolvedRestModel
            ok = executeUnaryRest(
                base = base,
                model = fallbackModel,
                b64Audio = b64Audio,
                item = item,
                needsTranslation = needsTranslation,
                includeThinking = !fallbackModel.contains("lite"),
                includePromptText = true,
            )
        }
        if (ok) {
            lastProcessedEndMs = item.chunkEndMs
        }
    }

    private data class SseOutcome(
        val succeeded: Boolean,
        val shouldRetryWithoutThinking: Boolean = false,
        val notFound: Boolean = false,
    )

    private fun executePlainTextSse(
        base: String,
        model: String,
        b64Audio: String,
        item: RestWorkItem,
    ): SseOutcome {
        val contextWords = originalRoller.recentContextWords(14)
        val bodyJson = buildPayloadJson(
            model = model,
            b64Audio = b64Audio,
            needsTranslation = false,
            plainTextOutput = true,
            includeThinking = !model.contains("lite"),
            includePromptText = true,
            contextWords = contextWords,
        )
        try {
            val req = Request.Builder()
                .url("$base/models/$model:streamGenerateContent?alt=sse")
                .addHeader("x-goog-api-key", config.apiKey.trim())
                .addHeader("Content-Type", "application/json")
                .addHeader("Accept", "text/event-stream")
                .post(bodyJson.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
                .build()

            restClient.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) {
                    val errText = resp.body?.string().orEmpty()
                    if (resp.code == 401 || resp.code == 403) {
                        reportErrorOnce("api_auth", "HTTP ${resp.code}: ${_safeSnippet(errText)}")
                        return SseOutcome(succeeded = true)
                    }
                    if (resp.code == 404) {
                        return SseOutcome(succeeded = false, notFound = true)
                    }
                    if (resp.code == 400) {
                        return SseOutcome(succeeded = false, shouldRetryWithoutThinking = true)
                    }
                    reportErrorOnce("provider_error", "HTTP ${resp.code}: ${_safeSnippet(errText)}")
                    return SseOutcome(succeeded = false)
                }

                val source = resp.body?.source() ?: return SseOutcome(succeeded = false)
                var currentText = ""

                while (!closed.get() && !paused.get()) {
                    val line = source.readUtf8Line() ?: break
                    if (!line.startsWith("data:")) continue
                    val jsonPart = line.removePrefix("data:").trim()
                    if (jsonPart.isEmpty() || jsonPart == "[DONE]") continue

                    val chunkText = extractNonThoughtCandidateText(jsonPart)
                    if (chunkText.isEmpty()) continue
                    currentText = mergeSseText(currentText, chunkText)
                }

                val clean = sanitizePlainTranscript(currentText)
                if (clean.isNotEmpty()) {
                    val rolled = originalRoller.appendChunk(
                        chunkText = clean,
                        resyncedJump = item.resyncedJump,
                    )
                    if (rolled.isNotEmpty()) {
                        emitRolledSubtitle(
                            rolledOrig = rolled,
                            isFinalTurn = true,
                            rawDeltaOrTurn = clean,
                        )
                    }
                }
                return SseOutcome(succeeded = true)
            }
        } catch (t: Throwable) {
            if (!closed.get()) {
                reportErrorOnce("provider_error", "Stream error: ${t.message ?: t.javaClass.simpleName}")
            }
            return SseOutcome(succeeded = false)
        }
    }

    private fun executeUnaryRest(
        base: String,
        model: String,
        b64Audio: String,
        item: RestWorkItem,
        needsTranslation: Boolean,
        includeThinking: Boolean,
        includePromptText: Boolean,
    ): Boolean {
        if (closed.get() || paused.get()) return false
        val contextWords = originalRoller.recentContextWords(14)
        val bodyJson = buildPayloadJson(
            model = model,
            b64Audio = b64Audio,
            needsTranslation = needsTranslation,
            plainTextOutput = !needsTranslation,
            includeThinking = includeThinking,
            includePromptText = includePromptText,
            contextWords = contextWords,
        )
        try {
            val req = Request.Builder()
                .url("$base/models/$model:generateContent")
                .addHeader("x-goog-api-key", config.apiKey.trim())
                .addHeader("Content-Type", "application/json")
                .post(bodyJson.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
                .build()

            restClient.newCall(req).execute().use { resp ->
                val rawBody = resp.body?.string().orEmpty()
                if (!resp.isSuccessful) {
                    if (resp.code == 400 && (includeThinking || !model.contains("transcribe"))) {
                        if (includeThinking) {
                            return executeUnaryRest(base, model, b64Audio, item, needsTranslation, includeThinking = false, includePromptText = includePromptText)
                        }
                    }
                    if (resp.code == 404) {
                        probeModelCatalogQuietly(force = true)
                    } else if (resp.code == 401 || resp.code == 403) {
                        reportErrorOnce("api_auth", "HTTP ${resp.code}: ${_safeSnippet(rawBody)}")
                    } else if (resp.code == 429) {
                        reportErrorOnce("rate_limit", "HTTP 429 rate limited")
                    } else {
                        reportErrorOnce("provider_error", "HTTP ${resp.code}: ${_safeSnippet(rawBody)}")
                    }
                    return false
                }

                val candidateText = extractNonThoughtCandidateText(rawBody)
                if (candidateText.isEmpty()) return true

                val cleanOrig: String
                val cleanTrans: String

                if (!needsTranslation) {
                    cleanOrig = sanitizePlainTranscript(candidateText)
                    cleanTrans = ""
                } else {
                    val jsonText = extractJsonObject(stripJsonFences(candidateText)) ?: return true
                    val parsed = JSONObject(jsonText)
                    cleanOrig = sanitizePlainTranscript(
                        parsed.optString("original_text", parsed.optString("text", "")),
                    )
                    cleanTrans = sanitizePlainTranscript(
                        parsed.optString("translated_text", ""),
                    )
                }

                if (cleanOrig.isEmpty()) return true

                val rolledOrig = originalRoller.appendChunk(
                    chunkText = cleanOrig,
                    resyncedJump = item.resyncedJump,
                )
                if (rolledOrig.isNotEmpty()) {
                    if (cleanTrans.isNotEmpty()) {
                        val rolledTrans = translatedRoller.appendChunk(
                            chunkText = cleanTrans,
                            resyncedJump = item.resyncedJump,
                        )
                        pushDisplayAndEvent(rolledOrig, rolledTrans.ifEmpty { rolledOrig }, isFinal = true)
                    } else {
                        emitRolledSubtitle(
                            rolledOrig = rolledOrig,
                            isFinalTurn = true,
                            rawDeltaOrTurn = cleanOrig,
                        )
                    }
                }
                return true
            }
        } catch (t: Throwable) {
            if (!closed.get()) {
                reportErrorOnce("provider_error", "Network request failed: ${t.message ?: t.javaClass.simpleName}")
            }
            return false
        }
    }

    // =========================================================================
    // Shared Rolling Emit + Optional Translation (Only When Enabled in Settings)
    // =========================================================================

    private fun emitRolledSubtitle(
        rolledOrig: String,
        isFinalTurn: Boolean,
        rawDeltaOrTurn: String,
    ) {
        val needsTranslation = config.outputMode != "original" &&
            !config.targetLanguageCode.equals(config.preferredLanguageCode ?: "auto", ignoreCase = true)

        if (!needsTranslation) {
            pushDisplayAndEvent(rolledOrig, rolledOrig, isFinal = isFinalTurn)
            return
        }

        var reqSeqToRun = -1
        synchronized(displayLock) {
            // In translated/bilingual modes, show latest translated buffer alongside live original immediately,
            // and fire throttled async translation when turn settles or every ~1.2s of new words.
            val currentTrans = lastDisplayedTrans.ifEmpty { rolledOrig }
            pushDisplayAndEventLocked(rolledOrig, currentTrans, isFinal = false)

            val now = System.currentTimeMillis()
            val shouldTranslateNow = (isFinalTurn || now - lastTranslationDispatchAtMs >= 1150L) &&
                rolledOrig != lastTranslatedSourceSnapshot

            if (shouldTranslateNow) {
                lastTranslationDispatchAtMs = now
                lastTranslatedSourceSnapshot = rolledOrig
                reqSeqToRun = ++lastTranslationReqSeq
            }
        }
        if (reqSeqToRun > 0) {
            val capturedSeq = reqSeqToRun
            ioExecutor.execute {
                translateRollingSnapshotAsync(
                    textToTranslate = rawDeltaOrTurn,
                    fullOrigViewport = rolledOrig,
                    seq = capturedSeq,
                    isFinal = isFinalTurn,
                )
            }
        }
    }

    private fun translateRollingSnapshotAsync(
        textToTranslate: String,
        fullOrigViewport: String,
        seq: Int,
        isFinal: Boolean,
    ) {
        if (closed.get() || paused.get()) return
        val base = config.endpointUrl.trim().trimEnd('/')
        val txModel = config.translationModel.trim().ifEmpty { "gemini-3.5-flash-lite" }
        val profanityRule = if (config.censorProfanity) {
            "Replace explicit profanity softly."
        } else {
            "Do NOT censor profanity; translate faithfully."
        }
        val prompt =
            "Translate the following spoken subtitle segment naturally into ${config.targetLanguageCode} (Style: ${config.translationStyle}. $profanityRule). Output ONLY the translated text without quotes or commentary:\n$textToTranslate"

        val genCfg = JSONObject().apply {
            if (!txModel.contains("lite")) {
                put("temperature", 0.15)
                if (base.contains("generativelanguage.googleapis.com") && txModel.startsWith("gemini-3")) {
                    put("thinkingConfig", JSONObject().put("thinkingLevel", "LOW"))
                }
            }
        }
        val body = JSONObject().apply {
            put(
                "contents",
                JSONArray().put(
                    JSONObject().put("parts", JSONArray().put(JSONObject().put("text", prompt))),
                ),
            )
            put("generationConfig", genCfg)
        }
        try {
            val req = Request.Builder()
                .url("$base/models/$txModel:generateContent")
                .addHeader("x-goog-api-key", config.apiKey.trim())
                .addHeader("Content-Type", "application/json")
                .post(body.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
                .build()
            restClient.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return
                val raw = resp.body?.string().orEmpty()
                val translatedSeg = sanitizePlainTranscript(extractNonThoughtCandidateText(raw))
                if (translatedSeg.isEmpty()) return
                synchronized(displayLock) {
                    if (seq < latestAppliedTranslationSeq) return
                    latestAppliedTranslationSeq = seq
                    val rolledTrans = translatedRoller.updateLiveTurn(
                        translatedSeg,
                        isFinal = isFinal,
                        isSpeculativeInterim = !isFinal,
                    ).ifEmpty { translatedSeg }
                    pushDisplayAndEventLocked(fullOrigViewport, rolledTrans, isFinal = isFinal)
                }
            }
        } catch (_: Throwable) {}
    }

    private fun pushDisplayAndEvent(orig: String, trans: String, isFinal: Boolean) {
        synchronized(displayLock) {
            pushDisplayAndEventLocked(orig, trans, isFinal)
        }
    }

    private fun pushDisplayAndEventLocked(orig: String, trans: String, isFinal: Boolean) {
        if (orig == lastDisplayedOrig && trans == lastDisplayedTrans && !isFinal) return
        lastDisplayedOrig = orig
        lastDisplayedTrans = trans

        overlayManager.updateSubtitleDirect(
            originalText = orig,
            translatedText = trans,
            outputMode = config.outputMode,
            statusBadge = "listening",
            isPaused = false,
        )

        val lang = config.preferredLanguageCode?.takeIf { it != "auto" } ?: "fa"
        val uiLine = when (config.outputMode) {
            "translated" -> trans
            "bilingual" -> "$orig\n$trans"
            else -> orig
        }
        NativeEventBus.dispatch { api ->
            api.onNativeSpeechResult(uiLine, lang, 0.95, isFinal)
        }
    }

    // =========================================================================
    // Payloads, Prompts & Model Discovery
    // =========================================================================

    private fun buildPayloadJson(
        model: String,
        b64Audio: String,
        needsTranslation: Boolean,
        plainTextOutput: Boolean,
        includeThinking: Boolean,
        includePromptText: Boolean,
        contextWords: String,
    ): JSONObject {
        val isLite = model.contains("lite")
        val isTranscribe = model.contains("transcribe")

        val partsArr = JSONArray().apply {
            if (includePromptText && !isTranscribe) {
                val prompt = buildPrompt(
                    needsTranslation = needsTranslation,
                    plainTextOutput = plainTextOutput,
                    contextWords = contextWords,
                )
                put(JSONObject().put("text", prompt))
            }
            put(
                JSONObject().put(
                    "inlineData",
                    JSONObject().apply {
                        put("mimeType", "audio/wav")
                        put("data", b64Audio)
                    },
                ),
            )
        }

        val root = JSONObject().put(
            "contents",
            JSONArray().put(JSONObject().put("parts", partsArr)),
        )

        if (!isTranscribe) {
            val genCfg = JSONObject().apply {
                if (!plainTextOutput) {
                    put("responseMimeType", "application/json")
                }
                if (!isLite) {
                    put("temperature", if (needsTranslation) 0.1 else 0.0)
                    if (includeThinking &&
                        config.endpointUrl.contains("generativelanguage.googleapis.com") &&
                        model.startsWith("gemini-3")
                    ) {
                        put(
                            "thinkingConfig",
                            JSONObject().put("thinkingLevel", "LOW"),
                        )
                    }
                }
            }
            root.put("generationConfig", genCfg)
        }
        return root
    }

    private fun buildPrompt(
        needsTranslation: Boolean,
        plainTextOutput: Boolean,
        contextWords: String,
    ): String {
        val src = config.preferredLanguageCode?.takeIf { it != "auto" }
        val isPersianSrc = src.equals("fa", ignoreCase = true)
        val langHint = when {
            isPersianSrc -> "Persian (Farsi, fa-IR) using clean standard Persian script with proper half-spaces (ZWNJ, e.g., می‌خواهم، کتاب‌ها)"
            src != null -> "spoken language ($src)"
            else -> "spoken language (auto-detect)"
        }
        val contextClause = if (contextWords.isNotBlank()) {
            " Preceding spoken words (use ONLY for topic/word continuity; do NOT repeat them unless clearly spoken again inside this clip): \"$contextWords\"."
        } else {
            ""
        }

        if (plainTextOutput) {
            return "You are an expert speech-to-text transcriber. Listen carefully and transcribe ONLY the spoken words verbatim in $langHint. Infer ambiguous consonants accurately from phonetic and grammatical context, never invent unheard words, never translate, and output zero labels, timestamps, or quotes. If only silence, music, or noise is present, output nothing.$contextClause"
        }
        if (!needsTranslation) {
            return "Transcribe speech verbatim in $langHint.$contextClause JSON only: {\"text\":\"...\",\"language_code\":\"${if (isPersianSrc) "fa" else "en"}\",\"confidence\":0.95}."
        }
        val profanityRule = if (config.censorProfanity) {
            "Replace explicit profanity softly."
        } else {
            "Do NOT censor profanity; translate faithfully."
        }
        return "Transcribe $langHint + natural translation into ${config.targetLanguageCode} (Style: ${config.translationStyle}. $profanityRule).$contextClause JSON only: {\"original_text\":\"...\",\"translated_text\":\"...\",\"language_code\":\"en\",\"confidence\":0.92}. If silent: {\"original_text\":\"\",\"translated_text\":\"\",\"language_code\":\"und\",\"confidence\":0.0}."
    }

    private fun probeModelCatalogQuietly(force: Boolean = false) {
        if (!force && modelProbeDone.getAndSet(true)) return
        val base = config.endpointUrl.trim().trimEnd('/')
        if (!base.contains("generativelanguage.googleapis.com")) return
        try {
            val req = Request.Builder()
                .url("$base/models")
                .addHeader("x-goog-api-key", config.apiKey.trim())
                .get()
                .build()
            restClient.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return
                val body = resp.body?.string().orEmpty()
                val arr = JSONObject(body).optJSONArray("models") ?: return
                val available = HashSet<String>()
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val methods = obj.optJSONArray("supportedGenerationMethods")
                    var supportsGen = false
                    if (methods != null) {
                        for (m in 0 until methods.length()) {
                            if (methods.optString(m) == "generateContent") {
                                supportsGen = true
                                break
                            }
                        }
                    }
                    if (!supportsGen) continue
                    val id = obj.optString("name", "").removePrefix("models/")
                    if (id.isNotEmpty()) available.add(id)
                }
                if (available.isEmpty()) return
                if (available.contains(resolvedRestModel)) return

                // Accuracy priority for Persian Speech-to-Text REST fallback.
                val preferredOrder = listOf(
                    "gemini-3.5-transcribe",
                    "gemini-3.8-flash",
                    "gemini-3.6-flash",
                    "gemini-3.5-flash-lite",
                    "gemini-2.5-flash-lite",
                )
                val match = preferredOrder.firstOrNull { available.contains(it) }
                    ?: available.firstOrNull { it.contains("transcribe") && !it.contains("live") }
                    ?: available.firstOrNull { it.contains("flash") && !it.contains("tts") && !it.contains("image") && !it.contains("lite") }
                    ?: available.firstOrNull { it.contains("flash") && !it.contains("tts") && !it.contains("image") }
                if (match != null) {
                    resolvedRestModel = match
                }
            }
        } catch (_: Throwable) {}
    }

    private fun initialRestModel(): String {
        val m = config.speechModel.trim()
        if (m.isNotEmpty() && !m.contains("live")) {
            return m
        }
        return "gemini-3.5-transcribe"
    }

    private fun toBcp47Hint(code: String?): String? {
        if (code == null || code.trim().isEmpty() || code.equals("auto", ignoreCase = true)) {
            return null
        }
        return when (code.trim().lowercase()) {
            "fa" -> "fa-IR"
            "en" -> "en-US"
            "ar" -> "ar-XA"
            "tr" -> "tr-TR"
            "fr" -> "fr-FR"
            "de" -> "de-DE"
            "es" -> "es-ES"
            "ru" -> "ru-RU"
            "ja" -> "ja-JP"
            "ko" -> "ko-KR"
            "zh" -> "zh-CN"
            "hi" -> "hi-IN"
            else -> code.trim()
        }
    }

    private fun mergeSseText(current: String, incoming: String): String {
        if (current.isEmpty()) return incoming
        if (incoming.startsWith(current)) return incoming
        if (current.endsWith(incoming)) return current
        return current + incoming
    }

    private fun sanitizePlainTranscript(raw: String): String {
        val trimmed = raw.replace(Regex("\\s+"), " ").trim()
        if (trimmed.isEmpty()) return ""
        val lower = trimmed.lowercase()
        if (lower == "[silence]" || lower == "(silence)" || lower == "[music]" ||
            lower == "(music)" || lower == "[inaudible]" || lower == "[no speech]" ||
            lower == "silence" || lower == "..." || lower == "…"
        ) {
            return ""
        }
        return trimmed
    }

    private fun reportErrorOnce(code: String, detail: String) {
        val now = System.currentTimeMillis()
        if (now - lastErrorReportedAtMs < 15000L) return
        lastErrorReportedAtMs = now
        NativeEventBus.dispatch { api ->
            api.onNativeError(code, detail)
        }
    }

    private fun _safeSnippet(raw: String): String {
        val clean = try {
            JSONObject(raw).optJSONObject("error")?.optString("message")
        } catch (_: Throwable) {
            null
        } ?: raw
        return clean.replace(Regex("\\s+"), " ").trim().take(160)
    }

    private fun evaluateVad(pcmBytes: ByteArray): Pair<Boolean, Boolean> {
        val sampleCount = pcmBytes.size / 2
        if (sampleCount <= 0) return Pair(false, true)
        val bb = ByteBuffer.wrap(pcmBytes).order(ByteOrder.LITTLE_ENDIAN)
        var sumSq = 0.0
        var maxAbs = 0
        for (i in 0 until sampleCount) {
            val s = bb.getShort(i * 2).toInt()
            val abs = if (s < 0) -s else s
            if (abs > maxAbs) maxAbs = abs
            sumSq += s.toDouble() * s.toDouble()
        }
        val isAllZero = maxAbs == 0
        if (isAllZero) {
            hangoverRemaining = 0
            return Pair(false, true)
        }
        val rms = sqrt(sumSq / sampleCount.toDouble())
        val threshold = max(minAbsoluteRms, noiseFloor * speechMarginFactor)
        val activeNow = rms >= threshold
        var hasSpeech = activeNow
        if (activeNow) {
            hangoverRemaining = hangoverFramesMax
        } else if (hangoverRemaining > 0) {
            hangoverRemaining--
            hasSpeech = true
        }
        if (!activeNow) {
            noiseFloor = (noiseFloor * 0.90) + (rms * 0.10)
            noiseFloor = noiseFloor.coerceIn(12.0, maxNoiseFloor)
        }
        return Pair(hasSpeech, false)
    }

    private fun normalizePcm16Agc(pcmBytes: ByteArray): ByteArray {
        val sampleCount = pcmBytes.size / 2
        if (sampleCount <= 0) return pcmBytes
        val bb = ByteBuffer.wrap(pcmBytes).order(ByteOrder.LITTLE_ENDIAN)
        var maxAbs = 0
        for (i in 0 until sampleCount) {
            val s = bb.getShort(i * 2).toInt()
            val a = if (s < 0) -s else s
            if (a > maxAbs) maxAbs = a
        }
        if (maxAbs < 6 || maxAbs >= 18000) return pcmBytes
        val gain = (18000.0 / maxAbs.toDouble()).coerceIn(1.0, 32.0)
        if (gain <= 1.15) return pcmBytes

        val out = ByteArray(sampleCount * 2)
        val outBb = ByteBuffer.wrap(out).order(ByteOrder.LITTLE_ENDIAN)
        for (i in 0 until sampleCount) {
            val s = bb.getShort(i * 2).toInt()
            val boosted = (s * gain).roundToInt().coerceIn(-32768, 32767).toShort()
            outBb.putShort(i * 2, boosted)
        }
        return out
    }

    private fun encodePcm16MonoWav(pcm: ByteArray, sampleRateHz: Int): ByteArray {
        val dataSize = pcm.size
        val out = ByteArray(44 + dataSize)
        val hdr = ByteBuffer.wrap(out, 0, 44).order(ByteOrder.LITTLE_ENDIAN)
        out[0] = 'R'.code.toByte(); out[1] = 'I'.code.toByte(); out[2] = 'F'.code.toByte(); out[3] = 'F'.code.toByte()
        hdr.putInt(4, 36 + dataSize)
        out[8] = 'W'.code.toByte(); out[9] = 'A'.code.toByte(); out[10] = 'V'.code.toByte(); out[11] = 'E'.code.toByte()
        out[12] = 'f'.code.toByte(); out[13] = 'm'.code.toByte(); out[14] = 't'.code.toByte(); out[15] = ' '.code.toByte()
        hdr.putInt(16, 16)
        hdr.putShort(20, 1)
        hdr.putShort(22, 1)
        hdr.putInt(24, sampleRateHz)
        hdr.putInt(28, sampleRateHz * 2)
        hdr.putShort(32, 2)
        hdr.putShort(34, 16)
        out[36] = 'd'.code.toByte(); out[37] = 'a'.code.toByte(); out[38] = 't'.code.toByte(); out[39] = 'a'.code.toByte()
        hdr.putInt(40, dataSize)
        System.arraycopy(pcm, 0, out, 44, dataSize)
        return out
    }

    private fun extractNonThoughtCandidateText(rawJson: String): String {
        return try {
            val root = JSONObject(rawJson)
            val candidates = root.optJSONArray("candidates") ?: return ""
            if (candidates.length() == 0) return ""
            val parts = candidates.getJSONObject(0)
                .optJSONObject("content")
                ?.optJSONArray("parts") ?: return ""
            val sb = StringBuilder()
            for (i in 0 until parts.length()) {
                val part = parts.optJSONObject(i) ?: continue
                if (part.optBoolean("thought", false)) continue
                val txText = part.optJSONObject("audioTranscription")?.optString("text", "")
                if (!txText.isNullOrEmpty()) {
                    sb.append(txText)
                    continue
                }
                val t = part.optString("text", "")
                if (t.isNotEmpty()) sb.append(t)
            }
            sb.toString()
        } catch (_: Throwable) {
            ""
        }
    }

    private fun stripJsonFences(raw: String): String {
        var s = raw.trim()
        if (s.startsWith("```")) {
            s = s.replaceFirst(Regex("^```[a-zA-Z]*\\s*"), "")
            s = s.replaceFirst(Regex("\\s*```$"), "")
        }
        return s.trim()
    }

    private fun extractJsonObject(raw: String): String? =
        Regex("\\{[\\s\\S]*\\}").find(raw)?.value

    companion object {
        private const val MAX_LIVE_RING_BYTES = 70400 // 2.2s @ 16kHz PCM16 mono max live ring
        private const val MIN_UTTERANCE_FLUSH_BYTES = 16000 // 500ms min utterance for clear phonetics
    }
}
