package com.example.rentiko

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val DEVELOPER_MODE_CHANNEL = "com.example.rentiko/developer_mode"
    private val VIBRATION_CHANNEL = "com.example.rentiko/vibration"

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VIBRATION_CHANNEL)
                .setMethodCallHandler { call, result ->
                    when (call.method) {
                        "vibrate" -> {
                            val duration = (call.argument<Int>("duration") ?: 100).toLong()
                            vibrateDevice(duration)
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                }
    }

    private fun vibrateDevice(duration: Long) {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vibratorManager?.defaultVibrator ?: (getSystemService(Context.VIBRATOR_SERVICE) as Vibrator)
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }

            if (vibrator != null && vibrator.hasVibrator()) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createOneShot(duration, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(duration)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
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

