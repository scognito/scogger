package it.scognito.scogger

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The player may think for a long time without touching the screen.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Lets the Dart side import progress saved by version 1.x.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "it.scognito.scogger/legacy")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> result.success(getSharedPreferences("ScoggerPrefs", MODE_PRIVATE).all)
                    else -> result.notImplemented()
                }
            }
    }
}
