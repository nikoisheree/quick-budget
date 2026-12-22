package com.example.quick_budget

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.quick_budget/notifications"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableNativeHighRefreshRate()
    }

    private fun enableNativeHighRefreshRate() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val modes = display?.supportedModes ?: return
            val highest = modes.maxByOrNull { it.refreshRate } ?: return
            val params: WindowManager.LayoutParams = window.attributes
            params.preferredDisplayModeId = highest.modeId
            window.attributes = params
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessGranted" -> {
                        result.success(isNotificationServiceEnabled())
                    }
                    "openAccessSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "consumeDetectedExpenses" -> {
                        val prefs = getSharedPreferences(
                            PaymentNotificationListener.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        val json = prefs.getString(
                            PaymentNotificationListener.KEY_PENDING_JSON,
                            "[]"
                        ) ?: "[]"
                        prefs.edit()
                            .putString(PaymentNotificationListener.KEY_PENDING_JSON, "[]")
                            .apply()
                        result.success(json)
                    }
                    "setAutoDetectEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val prefs = getSharedPreferences(
                            PaymentNotificationListener.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        prefs.edit()
                            .putBoolean(PaymentNotificationListener.KEY_ENABLED, enabled)
                            .apply()
                        result.success(enabled)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val cn = ComponentName(this, PaymentNotificationListener::class.java)
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
        return flat != null && flat.contains(cn.flattenToString())
    }
}
