package com.matnbebin.matnbebin.bridge

import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.matnbebin.matnbebin.capture.SubtitleForegroundService
import com.matnbebin.matnbebin.monitor.PlaybackAndAppMonitor
import com.matnbebin.matnbebin.overlay.SubtitleOverlayManager
import kotlinx.coroutines.CompletableDeferred

/**
 * Implements Pigeon's MatnbebinHostApi for Android Kotlin native services.
 */
class AndroidHostApiImpl(
    private val activityProvider: () -> Activity?,
    private val context: Context,
) : MatnbebinHostApi {
    private val overlayManager = SubtitleOverlayManager.getInstance(context)
    private var passiveMonitor: PlaybackAndAppMonitor? = null
    private var autoStartMonitoringEnabled = false

    private var pendingPermissionDeferred: CompletableDeferred<Boolean>? = null
    private var pendingProjectionDeferred: CompletableDeferred<Pair<Int, Intent?>>? = null

    fun onPermissionsResult(granted: Boolean) {
        pendingPermissionDeferred?.complete(granted)
        pendingPermissionDeferred = null
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_MEDIA_PROJECTION) {
            pendingProjectionDeferred?.complete(Pair(resultCode, data))
            pendingProjectionDeferred = null
        } else if (requestCode == REQ_OVERLAY_SETTINGS) {
            pendingPermissionDeferred?.complete(Settings.canDrawOverlays(context))
            pendingPermissionDeferred = null
        }
    }

    override suspend fun getPlatformCapabilities(): PlatformCapabilitiesPigeon {
        val sdk = Build.VERSION.SDK_INT
        val supportsPlayback = sdk >= Build.VERSION_CODES.Q
        val supportsOnDevice = if (sdk >= Build.VERSION_CODES.S) {
            SpeechRecognizer.isOnDeviceRecognitionAvailable(context) ||
                SpeechRecognizer.isRecognitionAvailable(context)
        } else {
            SpeechRecognizer.isRecognitionAvailable(context)
        }

        return PlatformCapabilitiesPigeon(
            supportsSystemAudioCapture = supportsPlayback,
            supportsOverlay = true,
            supportsAppSwitchDetection = true,
            supportsPlaybackStateDetection = true,
            supportsOnDeviceSpeech = supportsOnDevice,
            supportsPipSubtitles = false,
            supportsLiveActivity = false,
            osVersionLabel = "Android ${Build.VERSION.RELEASE} (API $sdk)",
            androidSdkInt = sdk.toLong(),
            limitationSummary = if (supportsPlayback) {
                "Apps with DRM or allowAudioPlaybackCapture=false block internal audio capture; Microphone mode stays available."
            } else {
                "Android 10+ (API 29) is required for internal playback capture; running in Microphone mode."
            },
        )
    }

    override suspend fun getPermissionStatus(): PermissionStatusPigeon {
        val mic = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED

        val notif = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        return PermissionStatusPigeon(
            microphoneGranted = mic,
            overlayGranted = Settings.canDrawOverlays(context),
            notificationGranted = notif,
            usageStatsGranted = PlaybackAndAppMonitor.hasUsageStatsPermission(context),
            notificationListenerGranted =
                PlaybackAndAppMonitor.hasNotificationListenerPermission(context),
            speechRecognitionGranted = mic,
            mediaProjectionReady = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q,
        )
    }

    override suspend fun requestMicrophonePermission(): Boolean {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return true
        }
        val act = activityProvider() ?: return false
        val deferred = CompletableDeferred<Boolean>()
        pendingPermissionDeferred = deferred
        ActivityCompat.requestPermissions(
            act,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            REQ_RUNTIME_PERMS,
        )
        return deferred.await()
    }

    override suspend fun requestNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        if (ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            return true
        }
        val act = activityProvider() ?: return false
        val deferred = CompletableDeferred<Boolean>()
        pendingPermissionDeferred = deferred
        ActivityCompat.requestPermissions(
            act,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_RUNTIME_PERMS,
        )
        return deferred.await()
    }

    override suspend fun requestOverlayPermission(): Boolean {
        if (Settings.canDrawOverlays(context)) return true
        val act = activityProvider() ?: return false
        val deferred = CompletableDeferred<Boolean>()
        pendingPermissionDeferred = deferred
        val intent = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:${context.packageName}"),
        )
        act.startActivityForResult(intent, REQ_OVERLAY_SETTINGS)
        return deferred.await()
    }

    override suspend fun openUsageStatsSettings() {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    override suspend fun openNotificationListenerSettings() {
        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    override suspend fun openAppSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:${context.packageName}"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    override suspend fun openExternalUrl(url: String) {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (t: Throwable) {
            NativeEventBus.dispatch { api ->
                api.onNativeError(
                    "open_url_failed",
                    "No browser available to open URL: ${t.message}",
                )
            }
        }
    }

    override suspend fun setAutoStartMonitoring(enabled: Boolean) {
        autoStartMonitoringEnabled = enabled
        if (enabled) {
            val monitor = passiveMonitor ?: PlaybackAndAppMonitor(context).also {
                passiveMonitor = it
            }
            monitor.start()
        } else {
            passiveMonitor?.stop()
        }
    }

    override suspend fun setMinimumMediaVolume(): Boolean {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return try {
            am.setStreamVolume(AudioManager.STREAM_MUSIC, 1, AudioManager.FLAG_SHOW_UI)
            true
        } catch (_: Throwable) {
            false
        }
    }

    override suspend fun startAudioCapture(config: CaptureConfigPigeon): Boolean {
        val micGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        if (!micGranted) {
            val ok = requestMicrophonePermission()
            if (!ok) return false
        }

        val useProjection =
            config.sourceMode == "systemPlayback" && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

        var resultCode = Activity.RESULT_CANCELED
        var resultData: Intent? = null

        if (useProjection) {
            val act = activityProvider() ?: return false
            val mgr = context.getSystemService(Context.MEDIA_PROJECTION_SERVICE)
                as MediaProjectionManager
            val deferred = CompletableDeferred<Pair<Int, Intent?>>()
            pendingProjectionDeferred = deferred
            act.startActivityForResult(mgr.createScreenCaptureIntent(), REQ_MEDIA_PROJECTION)
            val outcome = deferred.await()
            resultCode = outcome.first
            resultData = outcome.second
            if (resultCode != Activity.RESULT_OK || resultData == null) {
                return false
            }
        }

        val svcIntent = Intent(context, SubtitleForegroundService::class.java).apply {
            action = SubtitleForegroundService.ACTION_START
            putExtra(
                SubtitleForegroundService.EXTRA_SOURCE_MODE,
                if (useProjection) "systemPlayback" else "microphone",
            )
            putExtra(
                SubtitleForegroundService.EXTRA_PREFER_ON_DEVICE,
                config.preferOnDeviceSpeech,
            )
            putExtra(
                SubtitleForegroundService.EXTRA_LANGUAGE_TAG,
                config.preferredLanguageCode,
            )
            putExtra(
                SubtitleForegroundService.EXTRA_SAMPLE_RATE,
                config.sampleRateHz.toInt(),
            )
            putExtra(SubtitleForegroundService.EXTRA_RESULT_CODE, resultCode)
            if (resultData != null) {
                putExtra(SubtitleForegroundService.EXTRA_RESULT_DATA, resultData)
            }
            config.providerType?.let {
                putExtra(SubtitleForegroundService.EXTRA_PROVIDER_TYPE, it)
            }
            config.apiKey?.let {
                putExtra(SubtitleForegroundService.EXTRA_API_KEY, it)
            }
            config.endpointUrl?.let {
                putExtra(SubtitleForegroundService.EXTRA_ENDPOINT_URL, it)
            }
            config.speechModel?.let {
                putExtra(SubtitleForegroundService.EXTRA_SPEECH_MODEL, it)
            }
            config.translationModel?.let {
                putExtra(SubtitleForegroundService.EXTRA_TRANSLATION_MODEL, it)
            }
            config.targetLanguageCode?.let {
                putExtra(SubtitleForegroundService.EXTRA_TARGET_LANGUAGE, it)
            }
            config.outputMode?.let {
                putExtra(SubtitleForegroundService.EXTRA_OUTPUT_MODE, it)
            }
            config.qualityTier?.let {
                putExtra(SubtitleForegroundService.EXTRA_QUALITY_TIER, it)
            }
            config.translationStyle?.let {
                putExtra(SubtitleForegroundService.EXTRA_TRANSLATION_STYLE, it)
            }
            config.censorProfanity?.let {
                putExtra(SubtitleForegroundService.EXTRA_CENSOR_PROFANITY, it)
            }
            config.maxLines?.let {
                putExtra(SubtitleForegroundService.EXTRA_MAX_LINES, it.toInt())
            }
        }
        passiveMonitor?.stop()
        ContextCompat.startForegroundService(context, svcIntent)
        return true
    }

    override suspend fun stopAudioCapture() {
        val intent = Intent(context, SubtitleForegroundService::class.java).apply {
            action = SubtitleForegroundService.ACTION_STOP
        }
        context.startService(intent)
        if (autoStartMonitoringEnabled) {
            val monitor = passiveMonitor ?: PlaybackAndAppMonitor(context).also {
                passiveMonitor = it
            }
            monitor.start()
        }
    }

    override suspend fun pauseAudioCapture() {
        val intent = Intent(context, SubtitleForegroundService::class.java).apply {
            action = SubtitleForegroundService.ACTION_PAUSE
        }
        context.startService(intent)
    }

    override suspend fun resumeAudioCapture() {
        val intent = Intent(context, SubtitleForegroundService::class.java).apply {
            action = SubtitleForegroundService.ACTION_RESUME
        }
        context.startService(intent)
    }

    override suspend fun showOverlay(config: OverlayConfigPigeon) {
        overlayManager.show(config)
    }

    override suspend fun updateOverlayConfig(config: OverlayConfigPigeon) {
        overlayManager.updateConfig(config)
    }

    override suspend fun updateOverlaySubtitle(subtitle: OverlaySubtitlePigeon) {
        overlayManager.updateSubtitle(subtitle)
    }

    override suspend fun hideOverlay() {
        overlayManager.hide()
    }

    override suspend fun showAppSwitchPromptOverlay(prompt: AppSwitchPromptPigeon) {
        overlayManager.showAppSwitchPrompt(prompt)
    }

    override suspend fun showIosBroadcastPicker() {
        // Android no-op.
    }

    override suspend fun startIosPipSubtitles(config: OverlayConfigPigeon): Boolean = false

    override suspend fun stopIosPipSubtitles() {}

    override suspend fun updateIosLiveActivity(subtitle: OverlaySubtitlePigeon) {}

    override suspend fun startOnDeviceSpeech(languageTag: String?) {
        // Managed inside SubtitleForegroundService when preferOnDeviceSpeech is active.
    }

    override suspend fun stopOnDeviceSpeech() {}

    override suspend fun getDeviceHealth(): DeviceHealthPigeon {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val thermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            when (pm.currentThermalStatus) {
                PowerManager.THERMAL_STATUS_NONE,
                PowerManager.THERMAL_STATUS_LIGHT -> "nominal"
                PowerManager.THERMAL_STATUS_MODERATE -> "fair"
                PowerManager.THERMAL_STATUS_SEVERE -> "serious"
                else -> "critical"
            }
        } else {
            "nominal"
        }

        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        am.getMemoryInfo(memInfo)

        return DeviceHealthPigeon(
            thermalState = thermal,
            isLowPowerMode = pm.isPowerSaveMode,
            availableMemoryMb = memInfo.availMem / (1024L * 1024L),
        )
    }

    companion object {
        const val REQ_RUNTIME_PERMS = 5101
        const val REQ_MEDIA_PROJECTION = 5102
        const val REQ_OVERLAY_SETTINGS = 5103
    }
}
