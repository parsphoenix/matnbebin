package com.matnbebin.matnbebin.bridge

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Thread-safe singleton bridge routing high-frequency PCM16 audio frames and
 * Pigeon FlutterApi callbacks between ForegroundService and FlutterEngine.
 */
object NativeEventBus : EventChannel.StreamHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    @Volatile
    var flutterApi: MatnbebinFlutterApi? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun emitPcmFrame(bytes: ByteArray) {
        val sink = eventSink ?: return
        mainHandler.post {
            sink.success(bytes)
        }
    }

    fun dispatch(block: suspend (MatnbebinFlutterApi) -> Unit) {
        val api = flutterApi ?: return
        scope.launch {
            try {
                block(api)
            } catch (_: Throwable) {
                // Ignore if Flutter engine detached.
            }
        }
    }
}
