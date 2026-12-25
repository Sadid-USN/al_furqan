package com.example.al_furqan

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "al_furqan/storage")
            .setMethodCallHandler { call, result ->
                if (call.method != "capacity") {
                    result.notImplemented()
                } else {
                    val disk = StatFs(filesDir.absolutePath)
                    result.success(listOf(disk.availableBytes, disk.totalBytes))
                }
            }
    }
}
