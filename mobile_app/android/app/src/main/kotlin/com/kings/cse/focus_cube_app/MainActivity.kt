package com.kings.cse.focus_cube_app

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "focus_cube/app_blocking"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityServiceEnabled" -> result.success(isAccessibilityServiceEnabled())
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }
                    "setBlockingEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) {
                            result.error("invalid_args", "Missing 'enabled' value", null)
                            return@setMethodCallHandler
                        }
                        FocusBlockingPreferences.setBlockingEnabled(this, enabled)
                        result.success(true)
                    }
                    "isBlockingEnabled" -> {
                        result.success(FocusBlockingPreferences.isBlockingEnabled(this))
                    }
                    "setSessionActive" -> {
                        val active = call.argument<Boolean>("active")
                        if (active == null) {
                            result.error("invalid_args", "Missing 'active' value", null)
                            return@setMethodCallHandler
                        }
                        FocusBlockingPreferences.setSessionActive(this, active)
                        result.success(true)
                    }
                    "setBlockedPackages" -> {
                        val packages = call.argument<List<String>>("packages")
                        if (packages == null) {
                            result.error("invalid_args", "Missing 'packages' value", null)
                            return@setMethodCallHandler
                        }
                        FocusBlockingPreferences.setBlockedPackages(this, packages.toSet())
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val manager = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        val enabledServices = manager.getEnabledAccessibilityServiceList(
            AccessibilityServiceInfo.FEEDBACK_ALL_MASK
        )
        val expectedComponent = ComponentName(this, FocusAccessibilityService::class.java)
        return enabledServices.any { serviceInfo ->
            serviceInfo.resolveInfo.serviceInfo?.let { info ->
                val component = ComponentName(info.packageName, info.name)
                component == expectedComponent
            } ?: false
        }
    }
}
