package com.matnbebin.matnbebin.capture

import android.annotation.SuppressLint
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.MediaRecorder
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.NotificationCompat
import com.matnbebin.matnbebin.MainActivity
import com.matnbebin.matnbebin.R
import com.matnbebin.matnbebin.bridge.NativeEventBus
import com.matnbebin.matnbebin.monitor.PlaybackAndAppMonitor
import com.matnbebin.matnbebin.overlay.SubtitleOverlayManager
import java.io.OutputStream
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Android Foreground Service managing MediaProjection AudioPlaybackCapture (API 29+),
 * Microphone fallback, optional on-device SpeechRecognizer pipe (API 33+),
 * Play/Pause/App-Switch monitoring, and thermal throttling telemetry.
 */
class SubtitleForegroundService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val isCapturing = AtomicBoolean(false)
    private val isPaused = AtomicBoolean(false)
    private val userRequestedStop = AtomicBoolean(false)

    private var mediaProjection: MediaProjection? = null
    private var projectionCallback: MediaProjection.Callback? = null
    private var audioRecord: AudioRecord? = null
    private var captureThread: Thread? = null
    private var playbackMonitor: PlaybackAndAppMonitor? = null
    private var nativeCaptionEngine: NativeGeminiCaptionEngine? = null
    private var cpuWakeLock: PowerManager.WakeLock? = null

    private var speechRecognizer: SpeechRecognizer? = null
    private var pipeReadFd: ParcelFileDescriptor? = null
    private var pipeWriteStream: OutputStream? = null

    private var thermalListener: Any? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        activeInstance = this
        ensureNotificationChannel()
        playbackMonitor = PlaybackAndAppMonitor(this)
        registerThermalObserver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP, ACTION_STOP_FROM_NOTIFICATION, ACTION_STOP_FROM_OVERLAY -> {
                userRequestedStop.set(true)
                stopCaptureInternal()
                if (intent.action == ACTION_STOP_FROM_NOTIFICATION ||
                    intent.action == ACTION_STOP_FROM_OVERLAY
                ) {
                    NativeEventBus.dispatch { api ->
                        api.onCaptureStateChanged("stopped_by_overlay")
                        api.onOverlayQuickAction("stop")
                    }
                }
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_PAUSE -> {
                isPaused.set(true)
                nativeCaptionEngine?.setPaused(true)
                updateNotification(paused = true)
                return START_STICKY
            }
            ACTION_RESUME -> {
                isPaused.set(false)
                nativeCaptionEngine?.setPaused(false)
                updateNotification(paused = false)
                return START_STICKY
            }
            ACTION_PAUSE_FROM_NOTIFICATION, ACTION_RESUME_FROM_NOTIFICATION -> {
                val targetPaused = intent.action == ACTION_PAUSE_FROM_NOTIFICATION
                isPaused.set(targetPaused)
                nativeCaptionEngine?.setPaused(targetPaused)
                updateNotification(paused = targetPaused)
                NativeEventBus.dispatch { api -> api.onOverlayQuickAction("pauseToggle") }
                return START_STICKY
            }
            ACTION_START -> {
                userRequestedStop.set(false)
                val sourceMode = intent.getStringExtra(EXTRA_SOURCE_MODE) ?: "microphone"
                val preferOnDevice = intent.getBooleanExtra(EXTRA_PREFER_ON_DEVICE, false)
                val langTag = intent.getStringExtra(EXTRA_LANGUAGE_TAG)
                val sampleRate = intent.getIntExtra(EXTRA_SAMPLE_RATE, 16000)
                val providerType = intent.getStringExtra(EXTRA_PROVIDER_TYPE)
                val apiKey = intent.getStringExtra(EXTRA_API_KEY)
                val endpointUrl = intent.getStringExtra(EXTRA_ENDPOINT_URL)
                    ?: "https://generativelanguage.googleapis.com/v1beta"
                val speechModel = intent.getStringExtra(EXTRA_SPEECH_MODEL)
                    ?: "gemini-3.5-transcribe-live"
                val translationModel = intent.getStringExtra(EXTRA_TRANSLATION_MODEL)
                    ?: "gemini-3.5-flash-lite"
                val targetLang = intent.getStringExtra(EXTRA_TARGET_LANGUAGE) ?: "fa"
                val outputMode = intent.getStringExtra(EXTRA_OUTPUT_MODE) ?: "original"
                val qualityTier = intent.getStringExtra(EXTRA_QUALITY_TIER) ?: "fast"
                val translationStyle = intent.getStringExtra(EXTRA_TRANSLATION_STYLE) ?: "smartNatural"
                val censorProfanity = intent.getBooleanExtra(EXTRA_CENSOR_PROFANITY, false)
                val maxLines = intent.getIntExtra(EXTRA_MAX_LINES, 2)
                val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, Activity.RESULT_CANCELED)
                val resultData: Intent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(EXTRA_RESULT_DATA)
                }

                if (!startForegroundWithCorrectType(sourceMode == "systemPlayback")) {
                    stopSelf()
                    return START_NOT_STICKY
                }
                val nativeConfig = if (!preferOnDevice &&
                    providerType == "gemini" &&
                    !apiKey.isNullOrBlank()
                ) {
                    NativeCaptionConfig(
                        sourceMode = sourceMode,
                        preferredLanguageCode = langTag,
                        apiKey = apiKey,
                        endpointUrl = endpointUrl,
                        speechModel = speechModel,
                        translationModel = translationModel,
                        targetLanguageCode = targetLang,
                        outputMode = outputMode,
                        qualityTier = qualityTier,
                        translationStyle = translationStyle,
                        censorProfanity = censorProfanity,
                        maxLines = maxLines,
                    )
                } else {
                    null
                }
                startCapturePipeline(
                    sourceMode = sourceMode,
                    resultCode = resultCode,
                    resultData = resultData,
                    preferOnDevice = preferOnDevice,
                    languageTag = langTag,
                    sampleRate = sampleRate,
                    nativeConfig = nativeConfig,
                )
            }
        }
        return START_STICKY
    }

    private fun startForegroundWithCorrectType(useProjection: Boolean): Boolean {
        return try {
            val notification = buildNotification(paused = false)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val fgsType = if (useProjection) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION
                } else {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                }
                startForeground(NOTIFICATION_ID, notification, fgsType)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (se: SecurityException) {
            NativeEventBus.dispatch { api ->
                api.onNativeError(
                    "permission_denied",
                    "Foreground audio service permission denied: ${se.message ?: "missing permission"}",
                )
            }
            false
        } catch (t: Throwable) {
            NativeEventBus.dispatch { api ->
                api.onNativeError(
                    "service_stopped",
                    "Could not start foreground service: ${t.message ?: t.javaClass.simpleName}",
                )
            }
            false
        }
    }

    @SuppressLint("MissingPermission")
    private fun startCapturePipeline(
        sourceMode: String,
        resultCode: Int,
        resultData: Intent?,
        preferOnDevice: Boolean,
        languageTag: String?,
        sampleRate: Int,
        nativeConfig: NativeCaptionConfig?,
    ) {
        stopCaptureInternal()

        val channelConfig = AudioFormat.CHANNEL_IN_MONO
        val encoding = AudioFormat.ENCODING_PCM_16BIT
        val minBuf = AudioRecord.getMinBufferSize(sampleRate, channelConfig, encoding)
            .coerceAtLeast(sampleRate / 5 * 2)

        val record: AudioRecord? = try {
            if (
                sourceMode == "systemPlayback" &&
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                resultCode == Activity.RESULT_OK &&
                resultData != null
            ) {
                val mgr = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                val projection = mgr.getMediaProjection(resultCode, resultData)
                if (projection == null) {
                    NativeEventBus.dispatch { api ->
                        api.onNativeError("permission_denied", "MediaProjection token could not be obtained.")
                    }
                    stopSelf()
                    return
                }
                // Mandatory on Android 14+ (API 34-36) before creating capture sessions.
                val cb = object : MediaProjection.Callback() {
                    override fun onStop() {
                        val unexpected = !userRequestedStop.get() && isCapturing.get()
                        stopCaptureInternal()
                        if (unexpected) {
                            NativeEventBus.dispatch { api ->
                                api.onCaptureStateChanged("stopped_unexpected")
                            }
                        }
                        stopSelf()
                    }
                }
                projection.registerCallback(cb, mainHandler)
                projectionCallback = cb
                mediaProjection = projection

                val playbackConfig = AudioPlaybackCaptureConfiguration.Builder(projection)
                    .addMatchingUsage(AudioAttributes.USAGE_MEDIA)
                    .addMatchingUsage(AudioAttributes.USAGE_GAME)
                    .addMatchingUsage(AudioAttributes.USAGE_UNKNOWN)
                    .build()
                AudioRecord.Builder()
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(encoding)
                            .setSampleRate(sampleRate)
                            .setChannelMask(channelConfig)
                            .build(),
                    )
                    .setBufferSizeInBytes(minBuf * 2)
                    .setAudioPlaybackCaptureConfig(playbackConfig)
                    .build()
            } else {
                AudioRecord(
                    MediaRecorder.AudioSource.VOICE_RECOGNITION,
                    sampleRate,
                    channelConfig,
                    encoding,
                    minBuf * 2,
                )
            }
        } catch (se: SecurityException) {
            NativeEventBus.dispatch { api ->
                api.onNativeError(
                    "permission_denied",
                    "Audio capture permission rejected by Android OS: ${se.message ?: "RECORD_AUDIO required"}",
                )
            }
            stopCaptureInternal()
            stopSelf()
            return
        } catch (t: Throwable) {
            NativeEventBus.dispatch { api ->
                api.onNativeError(
                    "no_audio",
                    "AudioRecord initialization error: ${t.message ?: t.javaClass.simpleName}",
                )
            }
            stopCaptureInternal()
            stopSelf()
            return
        }

        if (record == null || record.state != AudioRecord.STATE_INITIALIZED) {
            NativeEventBus.dispatch { api ->
                api.onNativeError("permission_denied", "AudioRecord failed to initialize.")
            }
            stopCaptureInternal()
            stopSelf()
            return
        }

        audioRecord = record
        isCapturing.set(true)
        isPaused.set(false)
        acquirePartialWakeLock()
        playbackMonitor?.start()

        if (preferOnDevice) {
            startOnDeviceSpeechInternal(
                useAudioPipe = sourceMode == "systemPlayback",
                languageTag = languageTag,
                sampleRate = sampleRate,
            )
        } else if (nativeConfig != null) {
            nativeCaptionEngine = NativeGeminiCaptionEngine(
                config = nativeConfig,
                overlayManager = SubtitleOverlayManager.getInstance(this),
            ).also { it.start() }
        }

        try {
            record.startRecording()
        } catch (t: Throwable) {
            NativeEventBus.dispatch { api ->
                api.onNativeError("no_audio", "Audio recording start failed: ${t.message}")
            }
            stopCaptureInternal()
            stopSelf()
            return
        }
        NativeEventBus.dispatch { api -> api.onCaptureStateChanged("started") }

        captureThread = thread(start = true, name = "MatnbebinPcmCapture") {
            // 100 ms chunks at 16 kHz PCM16 mono = 3200 bytes.
            val audioMgr = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val chunkBytes = (sampleRate / 10) * 2
            val buffer = ByteArray(chunkBytes)
            var zeroMutedStreak = 0
            var totalAllZeroStreak = 0
            var volumeMutedNotified = false
            var drmNotified = false
            while (isCapturing.get()) {
                val read = record.read(buffer, 0, buffer.size)
                if (read > 1 && !isPaused.get()) {
                    val aligned = read - (read % 2)
                    if (aligned <= 0) continue

                    var allZero = true
                    for (idx in 0 until aligned) {
                        if (buffer[idx] != 0.toByte()) {
                            allZero = false
                            break
                        }
                    }

                    if (!allZero) {
                        zeroMutedStreak = 0
                        totalAllZeroStreak = 0
                        volumeMutedNotified = false
                        drmNotified = false
                    } else {
                        totalAllZeroStreak++
                        if (sourceMode == "systemPlayback" &&
                            audioMgr.getStreamVolume(AudioManager.STREAM_MUSIC) == 0
                        ) {
                            zeroMutedStreak++
                            if (zeroMutedStreak >= 15 && !volumeMutedNotified) {
                                volumeMutedNotified = true
                                NativeEventBus.dispatch { api ->
                                    api.onNativeError(
                                        "volume_muted",
                                        "Media volume is 0; Android AudioFlinger zeroes AudioPlaybackCapture output when muted.",
                                    )
                                }
                            }
                        } else {
                            zeroMutedStreak = 0
                            if (totalAllZeroStreak >= 180 && !drmNotified && nativeCaptionEngine != null) {
                                drmNotified = true
                                NativeEventBus.dispatch { api ->
                                    api.onNativeError(
                                        "drm_blocked",
                                        "18s of continuous zeroed playback frames",
                                    )
                                }
                            }
                        }
                    }

                    val slice = buffer.copyOf(aligned)
                    pipeWriteStream?.let { out ->
                        try {
                            out.write(slice)
                            out.flush()
                        } catch (_: Throwable) {}
                    }
                    val engine = nativeCaptionEngine
                    if (engine != null) {
                        engine.onPcmFrame(slice)
                    } else {
                        NativeEventBus.emitPcmFrame(slice)
                    }
                } else if (read < 0 && isCapturing.get()) {
                    // AudioRecord error (e.g., focus or projection invalidated by OS).
                    break
                }
            }
        }
    }

    private fun startOnDeviceSpeechInternal(
        useAudioPipe: Boolean,
        languageTag: String?,
        sampleRate: Int,
    ) {
        mainHandler.post {
            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                NativeEventBus.dispatch { api ->
                    api.onNativeError(
                        "os_unsupported",
                        "On-device SpeechRecognizer unavailable on this device.",
                    )
                }
                return@post
            }
            val recognizer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                SpeechRecognizer.isOnDeviceRecognitionAvailable(this)
            ) {
                SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            } else {
                SpeechRecognizer.createSpeechRecognizer(this)
            }
            speechRecognizer = recognizer

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
                )
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                if (!languageTag.isNullOrBlank()) {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, languageTag)
                }
                if (useAudioPipe && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val pipe = ParcelFileDescriptor.createPipe()
                    pipeReadFd = pipe[0]
                    pipeWriteStream = ParcelFileDescriptor.AutoCloseOutputStream(pipe[1])
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, pipe[0])
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
                    putExtra(
                        RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING,
                        AudioFormat.ENCODING_PCM_16BIT,
                    )
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, sampleRate)
                }
            }

            recognizer.setRecognitionListener(
                object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onEvent(eventType: Int, params: Bundle?) {}

                    override fun onPartialResults(partialResults: Bundle?) {
                        val text = partialResults
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()
                            ?.trim()
                        if (!text.isNullOrEmpty()) {
                            NativeEventBus.dispatch { api ->
                                api.onNativeSpeechResult(text, languageTag, 0.72, false)
                            }
                        }
                    }

                    override fun onResults(results: Bundle?) {
                        val text = results
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()
                            ?.trim()
                        if (!text.isNullOrEmpty()) {
                            NativeEventBus.dispatch { api ->
                                api.onNativeSpeechResult(text, languageTag, 0.85, true)
                            }
                        }
                        if (isCapturing.get()) {
                            mainHandler.postDelayed({ recognizer.startListening(intent) }, 120)
                        }
                    }

                    override fun onError(error: Int) {
                        if (isCapturing.get()) {
                            mainHandler.postDelayed({ recognizer.startListening(intent) }, 450)
                        }
                    }
                },
            )
            recognizer.startListening(intent)
        }
    }

    private fun stopCaptureInternal() {
        isCapturing.set(false)
        playbackMonitor?.stop()
        nativeCaptionEngine?.stop()
        nativeCaptionEngine = null
        releasePartialWakeLock()
        try {
            captureThread?.join(450)
        } catch (_: Throwable) {}
        captureThread = null
        try {
            audioRecord?.stop()
            audioRecord?.release()
        } catch (_: Throwable) {}
        audioRecord = null
        try {
            projectionCallback?.let { cb ->
                mediaProjection?.unregisterCallback(cb)
            }
        } catch (_: Throwable) {}
        projectionCallback = null
        try {
            mediaProjection?.stop()
        } catch (_: Throwable) {}
        mediaProjection = null

        mainHandler.post {
            try {
                speechRecognizer?.destroy()
            } catch (_: Throwable) {}
            speechRecognizer = null
        }
        try {
            pipeWriteStream?.close()
        } catch (_: Throwable) {}
        pipeWriteStream = null
        try {
            pipeReadFd?.close()
        } catch (_: Throwable) {}
        pipeReadFd = null
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Keep service running when user switches to video apps like YouTube/Instagram.
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        val unexpected = !userRequestedStop.get() && isCapturing.get()
        stopCaptureInternal()
        if (activeInstance === this) {
            activeInstance = null
        }
        unregisterThermalObserver()
        if (unexpected) {
            NativeEventBus.dispatch { api -> api.onCaptureStateChanged("stopped_unexpected") }
        }
        super.onDestroy()
    }

    private fun registerThermalObserver() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            val listener = PowerManager.OnThermalStatusChangedListener { status ->
                val stateName = when (status) {
                    PowerManager.THERMAL_STATUS_NONE,
                    PowerManager.THERMAL_STATUS_LIGHT -> "nominal"
                    PowerManager.THERMAL_STATUS_MODERATE -> "fair"
                    PowerManager.THERMAL_STATUS_SEVERE -> "serious"
                    else -> "critical"
                }
                NativeEventBus.dispatch { api ->
                    api.onThermalStateChanged(stateName)
                }
            }
            pm.addThermalStatusListener(listener)
            thermalListener = listener
        }
    }

    private fun unregisterThermalObserver() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            val listener = thermalListener as? PowerManager.OnThermalStatusChangedListener
            if (listener != null) {
                pm.removeThermalStatusListener(listener)
            }
        }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Matnbebin Live Subtitles",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Persistent controls while live subtitle capture is active."
            }
            val mgr = getSystemService(NotificationManager::class.java)
            mgr.createNotificationChannel(channel)
        }
    }

    private fun updateNotification(paused: Boolean) {
        val mgr = getSystemService(NotificationManager::class.java)
        mgr.notify(NOTIFICATION_ID, buildNotification(paused))
    }

    private fun buildNotification(paused: Boolean): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val pauseOrResumeIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, SubtitleForegroundService::class.java).apply {
                action = if (paused) {
                    ACTION_RESUME_FROM_NOTIFICATION
                } else {
                    ACTION_PAUSE_FROM_NOTIFICATION
                }
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val stopIntent = PendingIntent.getService(
            this,
            2,
            Intent(this, SubtitleForegroundService::class.java).apply {
                action = ACTION_STOP_FROM_NOTIFICATION
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_matnbebin)
            .setContentTitle("Matnbebin")
            .setContentText(
                if (paused) "Subtitles paused" else "Listening for live subtitles",
            )
            .setOngoing(true)
            .setContentIntent(openIntent)
            .addAction(
                0,
                if (paused) "Resume" else "Pause",
                pauseOrResumeIntent,
            )
            .addAction(0, "Stop", stopIntent)
            .build()
    }

    companion object {
        const val CHANNEL_ID = "matnbebin_live_subtitles"
        const val NOTIFICATION_ID = 4201
        const val ACTION_START = "com.matnbebin.ACTION_START"
        const val ACTION_STOP = "com.matnbebin.ACTION_STOP"
        const val ACTION_STOP_FROM_NOTIFICATION = "com.matnbebin.ACTION_STOP_FROM_NOTIFICATION"
        const val ACTION_STOP_FROM_OVERLAY = "com.matnbebin.ACTION_STOP_FROM_OVERLAY"
        const val ACTION_PAUSE = "com.matnbebin.ACTION_PAUSE"
        const val ACTION_RESUME = "com.matnbebin.ACTION_RESUME"
        const val ACTION_PAUSE_FROM_NOTIFICATION = "com.matnbebin.ACTION_PAUSE_FROM_NOTIFICATION"
        const val ACTION_RESUME_FROM_NOTIFICATION = "com.matnbebin.ACTION_RESUME_FROM_NOTIFICATION"

        @Volatile
        private var activeInstance: SubtitleForegroundService? = null

        fun stopFromOverlay(context: Context) {
            val inst = activeInstance
            if (inst != null) {
                inst.userRequestedStop.set(true)
                inst.mainHandler.post {
                    inst.stopCaptureInternal()
                    inst.stopSelf()
                }
            } else {
                try {
                    context.startService(
                        Intent(context, SubtitleForegroundService::class.java).apply {
                            action = ACTION_STOP_FROM_OVERLAY
                        },
                    )
                } catch (_: Throwable) {}
            }
            NativeEventBus.dispatch { api ->
                api.onCaptureStateChanged("stopped_by_overlay")
                api.onOverlayQuickAction("stop")
            }
        }

        fun togglePauseFromOverlay(): Boolean {
            val inst = activeInstance ?: run {
                NativeEventBus.dispatch { api -> api.onOverlayQuickAction("pauseToggle") }
                return false
            }
            val targetPaused = !inst.isPaused.get()
            inst.isPaused.set(targetPaused)
            inst.nativeCaptionEngine?.setPaused(targetPaused)
            inst.updateNotification(paused = targetPaused)
            NativeEventBus.dispatch { api -> api.onOverlayQuickAction("pauseToggle") }
            return targetPaused
        }

        const val EXTRA_SOURCE_MODE = "source_mode"
        const val EXTRA_PREFER_ON_DEVICE = "prefer_on_device"
        const val EXTRA_LANGUAGE_TAG = "language_tag"
        const val EXTRA_SAMPLE_RATE = "sample_rate"
        const val EXTRA_RESULT_CODE = "result_code"
        const val EXTRA_RESULT_DATA = "result_data"
        const val EXTRA_PROVIDER_TYPE = "provider_type"
        const val EXTRA_API_KEY = "api_key"
        const val EXTRA_ENDPOINT_URL = "endpoint_url"
        const val EXTRA_SPEECH_MODEL = "speech_model"
        const val EXTRA_TRANSLATION_MODEL = "translation_model"
        const val EXTRA_TARGET_LANGUAGE = "target_language"
        const val EXTRA_OUTPUT_MODE = "output_mode"
        const val EXTRA_QUALITY_TIER = "quality_tier"
        const val EXTRA_TRANSLATION_STYLE = "translation_style"
        const val EXTRA_CENSOR_PROFANITY = "censor_profanity"
        const val EXTRA_MAX_LINES = "max_lines"
    }

    private fun acquirePartialWakeLock() {
        try {
            if (cpuWakeLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            cpuWakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "matnbebin:LiveCaptionWakeLock",
            ).apply {
                setReferenceCounted(false)
                acquire(6 * 60 * 60 * 1000L)
            }
        } catch (_: Throwable) {}
    }

    private fun releasePartialWakeLock() {
        try {
            if (cpuWakeLock?.isHeld == true) {
                cpuWakeLock?.release()
            }
        } catch (_: Throwable) {}
        cpuWakeLock = null
    }
}
