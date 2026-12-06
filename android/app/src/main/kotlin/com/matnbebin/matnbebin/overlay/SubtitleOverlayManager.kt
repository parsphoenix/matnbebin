package com.matnbebin.matnbebin.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.matnbebin.matnbebin.bridge.AppSwitchPromptPigeon
import com.matnbebin.matnbebin.bridge.NativeEventBus
import com.matnbebin.matnbebin.bridge.OverlayConfigPigeon
import com.matnbebin.matnbebin.bridge.OverlaySubtitlePigeon
import kotlin.math.roundToInt

/**
 * Shared singleton Android WindowManager overlay controller (<5 MB RAM)
 * rendering crisp, hardware-accelerated, fullscreen-compatible 2- or 3-line
 * subtitles directly above video playback without waiting on Activity vsync.
 */
class SubtitleOverlayManager private constructor(private val appContext: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val windowManager =
        appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager

    private var rootView: LinearLayout? = null
    private var headerRow: LinearLayout? = null
    private var statusBadgeView: TextView? = null
    private var originalTextView: TextView? = null
    private var translatedTextView: TextView? = null
    private var appSwitchContainer: LinearLayout? = null
    private var layoutParams: WindowManager.LayoutParams? = null

    @Volatile
    private var currentConfig: OverlayConfigPigeon? = null
    private var lastAppliedScreenW = 0
    private var lastAppliedScreenH = 0

    fun show(config: OverlayConfigPigeon) {
        mainHandler.post {
            if (!Settings.canDrawOverlays(appContext)) {
                NativeEventBus.dispatch { api ->
                    api.onNativeError(
                        "overlay_restricted",
                        "Draw over other apps permission is not granted.",
                    )
                }
                return@post
            }
            currentConfig = config
            if (rootView == null) {
                createOverlayView(config)
            } else {
                applyConfigInternal(config)
            }
        }
    }

    fun updateConfig(config: OverlayConfigPigeon) {
        mainHandler.post {
            currentConfig = config
            if (rootView != null) {
                applyConfigInternal(config)
            }
        }
    }

    fun updateSubtitle(subtitle: OverlaySubtitlePigeon) {
        mainHandler.post {
            val container = rootView ?: return@post
            val lp = layoutParams ?: return@post
            val origView = originalTextView ?: return@post
            val transView = translatedTextView ?: return@post
            val badge = statusBadgeView ?: return@post

            // Re-fit bounds seamlessly if the video player toggled portrait/landscape.
            val (screenW, screenH) = currentScreenSize()
            val cfg = currentConfig
            if (cfg != null && (screenW != lastAppliedScreenW || screenH != lastAppliedScreenH)) {
                applyConfigInternal(cfg)
            }

            badge.text = when {
                subtitle.isPaused -> "● PAUSED"
                subtitle.statusBadge == "error" -> "● ERROR"
                subtitle.statusBadge == "warning" -> "● VOL 0"
                subtitle.statusBadge == "processing" -> "● AI"
                else -> "● LIVE"
            }
            badge.setTextColor(
                when {
                    subtitle.isPaused -> 0xFFFFB74D.toInt()
                    subtitle.statusBadge == "error" || subtitle.statusBadge == "warning" ->
                        0xFFFF6E6E.toInt()
                    else -> 0xFF7CE8A5.toInt()
                },
            )

        if (subtitle.originalText.isBlank() && subtitle.translatedText.isBlank()) {
            badge.requestLayout()
            badge.invalidate()
            return@post
        }

            when (subtitle.outputMode) {
                "original" -> {
                    origView.visibility = View.GONE
                    transView.visibility = View.VISIBLE
                    transView.text = subtitle.originalText
                }
                "translated" -> {
                    origView.visibility = View.GONE
                    transView.visibility = View.VISIBLE
                    transView.text = subtitle.translatedText
                }
                else -> {
                    origView.visibility =
                        if (subtitle.originalText.isNotBlank()) View.VISIBLE else View.GONE
                    origView.text = subtitle.originalText
                    transView.visibility = View.VISIBLE
                    transView.text = subtitle.translatedText
                }
            }

            // Force immediate ViewRootImpl layout + redraw without hammering system_server
            // WindowManager relayout on every tick (only updateViewLayout when size/bounds change).
            origView.requestLayout()
            origView.invalidate()
            transView.requestLayout()
            transView.invalidate()
            container.requestLayout()
            container.invalidate()
        }
    }

    /** Direct native fast-path helper for ForegroundService without waiting on Flutter UI isolate. */
    fun updateSubtitleDirect(
        originalText: String,
        translatedText: String,
        outputMode: String,
        statusBadge: String = "listening",
        isPaused: Boolean = false,
    ) {
        updateSubtitle(
            OverlaySubtitlePigeon(
                originalText = originalText,
                translatedText = translatedText,
                outputMode = outputMode,
                statusBadge = statusBadge,
                isInterim = false,
                isPaused = isPaused,
            ),
        )
    }

    fun showAppSwitchPrompt(prompt: AppSwitchPromptPigeon) {
        mainHandler.post {
            val container = appSwitchContainer ?: return@post
            val root = rootView ?: return@post
            val lp = layoutParams ?: return@post
            container.removeAllViews()
            container.visibility = View.VISIBLE

            val title = TextView(appContext).apply {
                text = "${prompt.appLabel}: ${prompt.promptText}"
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
                setPadding(0, dp(4), 0, dp(6))
            }
            container.addView(title)

            val row = LinearLayout(appContext).apply {
                orientation = LinearLayout.HORIZONTAL
            }

            fun makeChoiceBtn(label: String, decision: String, accent: Boolean): Button {
                return Button(appContext).apply {
                    text = label
                    isAllCaps = false
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
                    setTextColor(if (accent) Color.BLACK else Color.WHITE)
                    background = GradientDrawable().apply {
                        cornerRadius = dp(4).toFloat()
                        setColor(if (accent) 0xFFFF6D00.toInt() else 0xFF2B313D.toInt())
                    }
                    setPadding(dp(8), dp(2), dp(8), dp(2))
                    setOnClickListener {
                        container.visibility = View.GONE
                        NativeEventBus.dispatch { api ->
                            api.onAppSwitchUserDecision(decision, prompt.packageName)
                        }
                    }
                }
            }

            val marginParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                dp(30),
            ).apply { marginEnd = dp(6) }

            row.addView(makeChoiceBtn(prompt.acceptLabel, "accept", true), marginParams)
            row.addView(makeChoiceBtn(prompt.declineLabel, "decline", false), marginParams)
            row.addView(makeChoiceBtn(prompt.turnOffAllLabel, "turnOffAll", false))
            container.addView(row)
            root.requestLayout()
            if (root.isAttachedToWindow) {
                try {
                    windowManager.updateViewLayout(root, lp)
                } catch (_: Throwable) {}
            }
        }
    }

    fun hide() {
        mainHandler.post {
            rootView?.let { view ->
                try {
                    windowManager.removeViewImmediate(view)
                } catch (_: Throwable) {}
            }
            rootView = null
            headerRow = null
            statusBadgeView = null
            originalTextView = null
            translatedTextView = null
            appSwitchContainer = null
            layoutParams = null
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun createOverlayView(config: OverlayConfigPigeon) {
        val (screenWidth, screenHeight) = currentScreenSize()

        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED

        val params = WindowManager.LayoutParams(
            computeWidthPx(screenWidth, config.widthFraction, config.safeMarginDp),
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayType,
            flags,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
            applyPosition(this, config, screenWidth, screenHeight)
        }
        layoutParams = params

        val container = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(7), dp(12), dp(9))
        }

        val header = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val badge = TextView(appContext).apply {
            text = "● LIVE"
            setTextColor(0xFF7CE8A5.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10f)
            setShadowLayer(2f, 0f, 1f, 0xAA000000.toInt())
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f,
            )
        }
        statusBadgeView = badge
        header.addView(badge)

        fun smallAction(
            textLabel: String,
            bgColor: Int = 0x26FFFFFF,
            textColor: Int = 0xFFDCE3EE.toInt(),
            minW: Int = 40,
            onClick: () -> Unit,
        ): TextView {
            return TextView(appContext).apply {
                text = textLabel
                gravity = Gravity.CENTER
                isClickable = true
                isFocusable = false
                setTextColor(textColor)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
                setShadowLayer(2f, 0f, 1f, 0xAA000000.toInt())
                minWidth = dp(minW)
                minimumWidth = dp(minW)
                minHeight = dp(34)
                minimumHeight = dp(34)
                setPadding(dp(10), dp(5), dp(10), dp(5))
                background = GradientDrawable().apply {
                    cornerRadius = dp(8).toFloat()
                    setColor(bgColor)
                }
                setOnClickListener { onClick() }
            }
        }

        val actionMargin = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply { marginStart = dp(6) }

        header.addView(
            smallAction("−/+") {
                val cfg = currentConfig ?: return@smallAction
                val nextFraction = if (cfg.widthFraction > 0.72) 0.70 else 0.92
                val updated = OverlayConfigPigeon(
                    fontSize = cfg.fontSize,
                    widthFraction = nextFraction,
                    textColorArgb = cfg.textColorArgb,
                    originalTextColorArgb = cfg.originalTextColorArgb,
                    translatedTextColorArgb = cfg.translatedTextColorArgb,
                    backgroundColorArgb = cfg.backgroundColorArgb,
                    backgroundOpacity = cfg.backgroundOpacity,
                    maxLines = cfg.maxLines,
                    position = cfg.position,
                    customNormalizedX = cfg.customNormalizedX,
                    customNormalizedY = cfg.customNormalizedY,
                    safeMarginDp = cfg.safeMarginDp,
                    positionLocked = cfg.positionLocked,
                    isRtl = cfg.isRtl,
                )
                currentConfig = updated
                applyConfigInternal(updated)
                NativeEventBus.dispatch { api ->
                    api.onOverlayPositionSaved(
                        updated.customNormalizedX,
                        updated.customNormalizedY,
                        nextFraction,
                    )
                }
            },
            actionMargin,
        )
        header.addView(
            smallAction("⏯") {
                val pausedNow =
                    com.matnbebin.matnbebin.capture.SubtitleForegroundService.togglePauseFromOverlay()
                badge.text = if (pausedNow) "● PAUSED" else "● LIVE"
                badge.setTextColor(
                    if (pausedNow) 0xFFFFB74D.toInt() else 0xFF7CE8A5.toInt(),
                )
            },
            actionMargin,
        )
        header.addView(
            smallAction(
                textLabel = "✕",
                bgColor = 0x3DFF5C5C,
                textColor = 0xFFFFD0CA.toInt(),
                minW = 46,
            ) {
                hide()
                com.matnbebin.matnbebin.capture.SubtitleForegroundService.stopFromOverlay(appContext)
            },
            actionMargin,
        )
        headerRow = header
        container.addView(header)

        val origView = TextView(appContext).apply {
            visibility = View.GONE
            ellipsize = TextUtils.TruncateAt.END
            setLineSpacing(dp(2).toFloat(), 1.08f)
            setShadowLayer(4f, 0f, 1.5f, 0xCC000000.toInt())
            setPadding(0, dp(3), 0, dp(2))
        }
        originalTextView = origView
        container.addView(origView)

        val transView = TextView(appContext).apply {
            text = if (config.isRtl) {
                "متن‌ببین آماده • در حال دریافت صدای ویدیو..."
            } else {
                "Matnbebin ready • Listening to video audio..."
            }
            ellipsize = TextUtils.TruncateAt.END
            setLineSpacing(dp(2).toFloat(), 1.12f)
            setShadowLayer(4.5f, 0f, 1.5f, 0xDD000000.toInt())
            setPadding(0, dp(2), 0, 0)
        }
        translatedTextView = transView
        container.addView(transView)

        val switchBox = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.GONE
            setPadding(0, dp(6), 0, 0)
        }
        appSwitchContainer = switchBox
        container.addView(switchBox)

        val touchSlop = ViewConfiguration.get(appContext).scaledTouchSlop.toFloat()
        var downRawX = 0f
        var downRawY = 0f
        var startX = 0
        var startY = 0
        var hasDragged = false

        container.setOnTouchListener { _, event ->
            val cfg = currentConfig ?: return@setOnTouchListener false
            if (cfg.positionLocked) return@setOnTouchListener false
            val lp = layoutParams ?: return@setOnTouchListener false
            val (curW, curH) = currentScreenSize()

            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downRawX = event.rawX
                    downRawY = event.rawY
                    startX = lp.x
                    startY = lp.y
                    hasDragged = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downRawX
                    val dy = event.rawY - downRawY
                    if (!hasDragged && (dx * dx + dy * dy) < (touchSlop * touchSlop)) {
                        return@setOnTouchListener true
                    }
                    hasDragged = true
                    val marginPx = dp(cfg.safeMarginDp.roundToInt())
                    val maxX = (curW - lp.width - marginPx).coerceAtLeast(marginPx)
                    val maxY = (curH - dp(110) - marginPx).coerceAtLeast(marginPx)
                    lp.x = (startX + dx.roundToInt()).coerceIn(marginPx, maxX)
                    lp.y = (startY + dy.roundToInt()).coerceIn(marginPx, maxY)
                    try {
                        windowManager.updateViewLayout(container, lp)
                    } catch (_: Throwable) {}
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (hasDragged) {
                        val normX = (lp.x + lp.width / 2.0) / curW.toDouble()
                        val normY = lp.y / curH.toDouble()
                        NativeEventBus.dispatch { api ->
                            api.onOverlayPositionSaved(
                                normX.coerceIn(0.1, 0.9),
                                normY.coerceIn(0.05, 0.92),
                                cfg.widthFraction,
                            )
                        }
                    }
                    hasDragged = false
                    true
                }
                MotionEvent.ACTION_CANCEL -> {
                    hasDragged = false
                    true
                }
                else -> false
            }
        }

        rootView = container
        applyConfigInternal(config)
        windowManager.addView(container, params)
    }

    private fun applyConfigInternal(config: OverlayConfigPigeon) {
        val container = rootView ?: return
        val lp = layoutParams ?: return
        val (screenWidth, screenHeight) = currentScreenSize()
        lastAppliedScreenW = screenWidth
        lastAppliedScreenH = screenHeight

        lp.width = computeWidthPx(screenWidth, config.widthFraction, config.safeMarginDp)
        applyPosition(lp, config, screenWidth, screenHeight)

        val alpha = (config.backgroundOpacity.coerceIn(0.1, 1.0) * 255.0).roundToInt()
        val baseRgb = config.backgroundColorArgb.toInt() and 0x00FFFFFF
        val bgArgb = (alpha shl 24) or baseRgb
        container.background = GradientDrawable().apply {
            cornerRadius = dp(10).toFloat()
            setColor(bgArgb)
            setStroke(dp(1), 0x26FFFFFF)
        }

        val dir = if (config.isRtl) View.TEXT_DIRECTION_RTL else View.TEXT_DIRECTION_LTR
        val align = View.TEXT_ALIGNMENT_VIEW_START
        originalTextView?.apply {
            setTextColor(config.originalTextColorArgb.toInt())
            setTextSize(
                TypedValue.COMPLEX_UNIT_SP,
                (config.fontSize - 2.0).coerceAtLeast(11.0).toFloat(),
            )
            maxLines = config.maxLines.toInt().coerceIn(2, 3)
            textDirection = dir
            textAlignment = align
        }
        translatedTextView?.apply {
            setTextColor(config.translatedTextColorArgb.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, config.fontSize.toFloat())
            maxLines = config.maxLines.toInt().coerceIn(2, 3)
            textDirection = dir
            textAlignment = align
        }

        if (container.isAttachedToWindow) {
            try {
                windowManager.updateViewLayout(container, lp)
            } catch (_: Throwable) {}
        }
    }

    private fun currentScreenSize(): Pair<Int, Int> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windowManager.currentWindowMetrics.bounds
            Pair(bounds.width().coerceAtLeast(320), bounds.height().coerceAtLeast(320))
        } else {
            val metrics = appContext.resources.displayMetrics
            Pair(metrics.widthPixels.coerceAtLeast(320), metrics.heightPixels.coerceAtLeast(320))
        }
    }

    private fun computeWidthPx(
        screenWidth: Int,
        widthFraction: Double,
        safeMarginDp: Double,
    ): Int {
        val marginPx = dp(safeMarginDp.roundToInt()) * 2
        val maxAvailable = (screenWidth - marginPx).coerceAtLeast(dp(180))
        return (screenWidth * widthFraction.coerceIn(0.45, 0.96)).roundToInt()
            .coerceAtMost(maxAvailable)
    }

    private fun applyPosition(
        lp: WindowManager.LayoutParams,
        config: OverlayConfigPigeon,
        screenWidth: Int,
        screenHeight: Int,
    ) {
        val marginPx = dp(config.safeMarginDp.roundToInt())
        val centeredX = ((screenWidth - lp.width) / 2).coerceAtLeast(marginPx)
        lp.x = when (config.position) {
            "custom" -> ((screenWidth * config.customNormalizedX) - lp.width / 2.0)
                .roundToInt()
                .coerceIn(marginPx, (screenWidth - lp.width - marginPx).coerceAtLeast(marginPx))
            else -> centeredX
        }
        lp.y = when (config.position) {
            "top" -> marginPx + dp(28)
            "middle" -> (screenHeight * 0.44).roundToInt()
            "custom" -> (screenHeight * config.customNormalizedY)
                .roundToInt()
                .coerceIn(marginPx, (screenHeight - dp(120) - marginPx).coerceAtLeast(marginPx))
            else -> (screenHeight - dp(155) - marginPx).coerceAtLeast(marginPx)
        }
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            appContext.resources.displayMetrics,
        ).roundToInt()
    }

    companion object {
        @Volatile
        private var instance: SubtitleOverlayManager? = null

        fun getInstance(context: Context): SubtitleOverlayManager {
            return instance ?: synchronized(this) {
                instance ?: SubtitleOverlayManager(context.applicationContext).also {
                    instance = it
                }
            }
        }
    }
}
