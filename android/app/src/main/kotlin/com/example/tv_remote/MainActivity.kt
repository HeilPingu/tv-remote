package com.example.tv_remote

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Catches the phone's volume buttons while the remote is open, and sends
// them to the Flutter side so they control the TV instead of the phone.
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var intercept = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "tv_remote/volume_keys"
        )
        channel?.setMethodCallHandler { call, result ->
            if (call.method == "setEnabled") {
                intercept = call.arguments as? Boolean ?: false
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun isVolumeKey(keyCode: Int) =
        keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (intercept && isVolumeKey(keyCode)) {
            // Holding the button repeats this automatically.
            channel?.invokeMethod(
                if (keyCode == KeyEvent.KEYCODE_VOLUME_UP) "up" else "down",
                null
            )
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent?): Boolean {
        if (intercept && isVolumeKey(keyCode)) return true
        return super.onKeyUp(keyCode, event)
    }
}
