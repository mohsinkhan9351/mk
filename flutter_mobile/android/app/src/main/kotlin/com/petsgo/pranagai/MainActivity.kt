package com.petsgo.pranagai

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    companion object {
        const val ACTION_OPEN_DIRECT_SCAN = "com.petsgo.pranagai.OPEN_DIRECT_SCAN"
        private const val DIRECT_SCAN_ROUTE = "/health-check"
    }

    override fun getInitialRoute(): String {
        return if (intent?.action == ACTION_OPEN_DIRECT_SCAN) {
            DIRECT_SCAN_ROUTE
        } else {
            super.getInitialRoute() ?: "/"
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == ACTION_OPEN_DIRECT_SCAN) {
            flutterEngine?.navigationChannel?.pushRoute(DIRECT_SCAN_ROUTE)
        }
    }
}
