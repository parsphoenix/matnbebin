package com.matnbebin.matnbebin

import android.content.Intent
import android.content.pm.PackageManager
import com.matnbebin.matnbebin.bridge.AndroidHostApiImpl
import com.matnbebin.matnbebin.bridge.MatnbebinFlutterApi
import com.matnbebin.matnbebin.bridge.MatnbebinHostApi
import com.matnbebin.matnbebin.bridge.NativeEventBus
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    private var hostApiImpl: AndroidHostApiImpl? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val impl = AndroidHostApiImpl(
            activityProvider = { this },
            context = applicationContext,
        )
        hostApiImpl = impl

        MatnbebinHostApi.setUp(messenger, impl)
        NativeEventBus.flutterApi = MatnbebinFlutterApi(messenger)
        EventChannel(messenger, "com.matnbebin/audio_pcm_stream")
            .setStreamHandler(NativeEventBus)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == AndroidHostApiImpl.REQ_RUNTIME_PERMS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            hostApiImpl?.onPermissionsResult(granted)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        hostApiImpl?.onActivityResult(requestCode, resultCode, data)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MatnbebinHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        NativeEventBus.flutterApi = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
