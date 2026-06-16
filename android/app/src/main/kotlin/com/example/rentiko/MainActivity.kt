package com.example.rentiko

import io.flutter.embedding.android.FlutterActivity
import android.os.Bundle
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.provider.Settings
import android.content.Intent

class MainActivity : FlutterActivity() {
    private val DEVELOPER_MODE_CHANNEL = "com.example.rentiko/developer_mode"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVELOPER_MODE_CHANNEL)
                .setMethodCallHandler { call, result ->
                    when (call.method) {
                        "isDeveloperModeEnabled" -> {
                            val isEnabled = checkDeveloperMode()
                            result.success(isEnabled)
                        }
                        "openDeveloperSettings" -> {
                            openDeveloperSettings()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                }
    }

    private fun checkDeveloperMode(): Boolean {
        return Settings.Secure.getInt(applicationContext.contentResolver, 
                Settings.Secure.DEVELOPMENT_SETTINGS_ENABLED, 0) != 0
    }

    private fun openDeveloperSettings() {
        val intent = Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
        startActivity(intent)
    }
}
