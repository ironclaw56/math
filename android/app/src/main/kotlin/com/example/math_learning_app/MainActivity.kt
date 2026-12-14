package com.example.math_learning_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/apk")
            .setMethodCallHandler { call, result ->
                if (call.method == "apkPath") {
                    result.success(applicationInfo.sourceDir)
                } else {
                    result.notImplemented()
                }
            }
    }
}
