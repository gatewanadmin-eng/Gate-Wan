package com.gatewan.gatewan

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "gatewan/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "gpuInfo" -> {
                        result.success(null)
                    }
                    "openInternetPanel" -> {
                        var opened = false
                        try {
                            startActivity(Intent(Settings.Panel.ACTION_INTERNET_CONNECTIVITY))
                            opened = true
                        } catch (_: Exception) {
                            try {
                                startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS))
                                opened = true
                            } catch (_: Exception) {
                                opened = false
                            }
                        }
                        result.success(opened)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
