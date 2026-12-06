package com.matnbebin.matnbebin.monitor

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.service.notification.NotificationListenerService
import com.matnbebin.matnbebin.bridge.NativeEventBus

/**
 * NotificationListenerService enabling Play-compliant MediaSessionManager
 * playback Play/Pause detection without using AccessibilityService.
 */
class MatnbebinNotificationListenerService : NotificationListenerService()

/**
 * Monitors active playback Play/Pause state via MediaSessionManager and
 * foreground app changes via UsageStatsManager (when permitted by the user).
 */
class PlaybackAndAppMonitor(private val context: Context) {
    private val handler = Handler(Looper.getMainLooper())
    private var isMonitoring = false
    private var lastForegroundPackage: String = context.packageName
    private var lastIsPlaying: Boolean? = null

    private var activeController: MediaController? = null
    private var sessionManager: MediaSessionManager? = null
    private var pendingPauseRunnable: Runnable? = null

    private val controllerCallback = object : MediaController.Callback() {
        override fun onPlaybackStateChanged(state: PlaybackState?) {
            val stateCode = state?.state ?: return
            if (stateCode == PlaybackState.STATE_NONE) return

            val playing = stateCode == PlaybackState.STATE_PLAYING ||
                stateCode == PlaybackState.STATE_BUFFERING
            val pkg = activeController?.packageName
            handlePlaybackSignal(playing = playing, packageName = pkg)
        }
    }

    private fun handlePlaybackSignal(playing: Boolean, packageName: String?) {
        if (playing) {
            pendingPauseRunnable?.let { handler.removeCallbacks(it) }
            pendingPauseRunnable = null
            if (lastIsPlaying != true) {
                lastIsPlaying = true
                NativeEventBus.dispatch { api ->
                    api.onPlaybackStateChanged(true, packageName)
                }
            }
            return
        }

        // Debounce transient buffer/track switches so pause/resume never flaps.
        if (lastIsPlaying == false) return
        pendingPauseRunnable?.let { handler.removeCallbacks(it) }
        val pauseTask = Runnable {
            pendingPauseRunnable = null
            if (!isMonitoring) return@Runnable
            if (lastIsPlaying != false) {
                lastIsPlaying = false
                NativeEventBus.dispatch { api ->
                    api.onPlaybackStateChanged(false, packageName)
                }
            }
        }
        pendingPauseRunnable = pauseTask
        handler.postDelayed(pauseTask, 650L)
    }

    private val sessionsListener =
        MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
            attachTopMediaController(controllers)
        }

    private val usagePollRunnable = object : Runnable {
        override fun run() {
            if (!isMonitoring) return
            pollForegroundPackage()
            handler.postDelayed(this, 1800L)
        }
    }

    fun start() {
        if (isMonitoring) return
        isMonitoring = true
        lastForegroundPackage = context.packageName
        startMediaSessionMonitoring()
        if (hasUsageStatsPermission(context)) {
            handler.postDelayed(usagePollRunnable, 1500L)
        }
    }

    fun stop() {
        isMonitoring = false
        pendingPauseRunnable?.let { handler.removeCallbacks(it) }
        pendingPauseRunnable = null
        handler.removeCallbacks(usagePollRunnable)
        try {
            activeController?.unregisterCallback(controllerCallback)
        } catch (_: Throwable) {}
        activeController = null
        lastIsPlaying = null
        try {
            sessionManager?.removeOnActiveSessionsChangedListener(sessionsListener)
        } catch (_: Throwable) {}
        sessionManager = null
    }

    private fun startMediaSessionMonitoring() {
        if (!hasNotificationListenerPermission(context)) return
        try {
            val mgr = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            sessionManager = mgr
            val component = ComponentName(context, MatnbebinNotificationListenerService::class.java)
            mgr.addOnActiveSessionsChangedListener(sessionsListener, component, handler)
            attachTopMediaController(mgr.getActiveSessions(component))
        } catch (_: SecurityException) {
            // Permission revoked mid-session; fall back gracefully to VAD silence detection.
        }
    }

    private fun attachTopMediaController(controllers: List<MediaController>?) {
        try {
            activeController?.unregisterCallback(controllerCallback)
        } catch (_: Throwable) {}
        val next = controllers?.firstOrNull { it.packageName != context.packageName }
        activeController = next
        if (next != null) {
            next.registerCallback(controllerCallback, handler)
            val st = next.playbackState?.state ?: PlaybackState.STATE_NONE
            if (st != PlaybackState.STATE_NONE) {
                val playing = st == PlaybackState.STATE_PLAYING ||
                    st == PlaybackState.STATE_BUFFERING
                handlePlaybackSignal(playing = playing, packageName = next.packageName)
            }
        }
    }

    private fun pollForegroundPackage() {
        try {
            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val end = System.currentTimeMillis()
            val begin = end - 5000L
            val events = usm.queryEvents(begin, end)
            val event = UsageEvents.Event()
            var latestPkg: String? = null
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                    latestPkg = event.packageName
                }
            }
            if (latestPkg != null &&
                latestPkg != context.packageName &&
                latestPkg != lastForegroundPackage
            ) {
                lastForegroundPackage = latestPkg
                val label = resolveAppLabel(latestPkg)
                NativeEventBus.dispatch { api ->
                    api.onForegroundAppChanged(latestPkg, label)
                }
            }
        } catch (_: Throwable) {
            // Ignore transient UsageStats error.
        }
    }

    private fun resolveAppLabel(packageName: String): String {
        return try {
            val pm = context.packageManager
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            pm.getApplicationLabel(info).toString()
        } catch (_: Throwable) {
            packageName
        }
    }

    companion object {
        fun hasUsageStatsPermission(context: Context): Boolean {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            }
            return mode == AppOpsManager.MODE_ALLOWED
        }

        fun hasNotificationListenerPermission(context: Context): Boolean {
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            val component = ComponentName(
                context,
                MatnbebinNotificationListenerService::class.java,
            ).flattenToString()
            return flat.split(":").any { it.equals(component, ignoreCase = true) }
        }
    }
}
