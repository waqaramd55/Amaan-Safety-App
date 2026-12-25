package com.example.amaan

import android.Manifest
import android.annotation.SuppressLint
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/** Keeps the app, motion sensor and microphone working while the app is not on screen. */
class ProtectionService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    // Held until protection is turned off, because the motion sensor stops when the phone sleeps.
    @SuppressLint("WakelockTimeout")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            val notification = Notifications.protection(this)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                startForeground(Notifications.PROTECTION_ID, notification, allowedTypes(this))
            } else {
                startForeground(Notifications.PROTECTION_ID, notification)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Could not run in the background", e)
            stopSelf()
            return START_NOT_STICKY
        }
        if (wakeLock == null) {
            wakeLock = getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "amaan:protection")
                .apply { acquire() }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
        isRunning = false
        super.onDestroy()
    }

    companion object {
        private const val TAG = "ProtectionService"

        @Volatile
        var isRunning = false
            private set

        /** Must be called while the app is on screen. Returns false if Android refuses. */
        fun start(context: Context): Boolean {
            if (allowedTypes(context) == 0) return false
            return try {
                val intent = Intent(context, ProtectionService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                isRunning = true
                true
            } catch (e: Exception) {
                Log.e(TAG, "Could not start", e)
                false
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ProtectionService::class.java))
        }

        /** Android only allows the service types whose permission was granted. */
        private fun allowedTypes(context: Context): Int {
            fun granted(permission: String) =
                context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

            var types = 0
            if (granted(Manifest.permission.RECORD_AUDIO)) {
                types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            }
            if (granted(Manifest.permission.ACCESS_FINE_LOCATION) ||
                granted(Manifest.permission.ACCESS_COARSE_LOCATION)
            ) {
                types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            }
            return types
        }
    }
}
