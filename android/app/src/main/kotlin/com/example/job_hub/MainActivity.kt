package com.example.job_hub

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.smny.job_hub/environment",
        ).setMethodCallHandler { call, result ->
            if (call.method != "getEnvironment") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            result.success(
                when (applicationContext.packageName) {
                    "com.smny.job_hub.dev" -> "development"
                    "com.smny.job_hub" -> "production"
                    else -> null
                },
            )
        }
    }
}
