package com.travelplanner.travel_planner

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // tam aktarım: alan telefonun boş alanı (uygulama klasörünün diski)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "china_travel/storage").setMethodCallHandler { call, result ->
            if (call.method == "freeBytes") {
                result.success(StatFs(filesDir.path).availableBytes)
            } else {
                result.notImplemented()
            }
        }
    }
}
