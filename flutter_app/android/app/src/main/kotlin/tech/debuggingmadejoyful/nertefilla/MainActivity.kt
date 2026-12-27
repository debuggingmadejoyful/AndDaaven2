package tech.debuggingmadejoyful.nertefilla

import android.os.Build
import android.view.WindowInsets
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "davening/insets").setMethodCallHandler { call, result ->
            when (call.method) {
                "statusBarTop" -> result.success(statusBarTop())
                else -> result.notImplemented()
            }
        }
    }

    private fun statusBarTop(): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return window.decorView.rootWindowInsets?.getInsets(WindowInsets.Type.statusBars())?.top
    }
}
