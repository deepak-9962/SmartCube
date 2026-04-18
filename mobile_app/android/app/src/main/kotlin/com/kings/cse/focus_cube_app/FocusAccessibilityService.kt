package com.kings.cse.focus_cube_app

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent

class FocusAccessibilityService : AccessibilityService() {
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        if (!FocusBlockingPreferences.isBlockingEnabled(this)) return
        if (!FocusBlockingPreferences.isSessionActive(this)) return

        val packageName = event.packageName?.toString() ?: return
        if (packageName == this.packageName) return

        val blockedPackages = FocusBlockingPreferences.getBlockedPackages(this)
        if (blockedPackages.contains(packageName)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
    }

    override fun onInterrupt() {
        // No-op.
    }
}
