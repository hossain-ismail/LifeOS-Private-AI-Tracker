package com.codenestify.lifeos

import android.app.ActivityManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.StatFs
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Reads total memory and free storage so the app can say whether a
        // downloadable AI model fits. Needs no permission.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.codenestify.lifeos/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "profile" -> {
                        val manager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
                        val memory = ActivityManager.MemoryInfo()
                        manager.getMemoryInfo(memory)
                        val storage = StatFs(filesDir.path)
                        result.success(
                            mapOf(
                                "totalRamBytes" to memory.totalMem,
                                "freeStorageBytes" to storage.availableBytes,
                            )
                        )
                    }
                    // True on Wi-Fi or any connection not charged by the
                    // megabyte; false on mobile data; null when unknown.
                    "unmetered" -> {
                        val cm = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
                        val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                        result.success(
                            caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
