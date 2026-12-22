package com.example.quick_budget

import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val modes = display?.supportedModes ?: return
                val highest = modes.maxByOrNull { it.refreshRate } ?: return
                val params: WindowManager.LayoutParams = window.attributes
                params.preferredDisplayModeId = highest.modeId
                window.attributes = params
            }
        } catch (_: Throwable) {
            // Safely fall back to system default refresh rate.
        }
    }
}
