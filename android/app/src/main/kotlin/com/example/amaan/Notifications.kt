package com.example.amaan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build

object Notifications {
    const val PROTECTION_ID = 1
    private const val ALERT_ID = 2
    private const val PROTECTION_CHANNEL = "protection"
    private const val ALERT_CHANNEL = "alert"

    /** The notification that Android requires while protection runs in the background. */
    fun protection(context: Context): Notification =
        builder(context, PROTECTION_CHANNEL, "Protection status", NotificationManager.IMPORTANCE_LOW)
            .setContentTitle("Amaan protection is on")
            .setContentText("Shake your phone or say your keyword to send an alert.")
            .addAction(action(context, "Turn off", NotificationActionReceiver.TURN_OFF))
            .build()

    fun showAlert(context: Context, title: String, text: String, button: String) {
        val notification =
            builder(context, ALERT_CHANNEL, "Emergency alerts", NotificationManager.IMPORTANCE_HIGH)
                .setContentTitle(title)
                .setContentText(text)
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .addAction(action(context, button, NotificationActionReceiver.ALERT_ACTION))
                .build()
        manager(context).notify(ALERT_ID, notification)
    }

    fun clearAlert(context: Context) = manager(context).cancel(ALERT_ID)

    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    @Suppress("DEPRECATION") // The old builder is only used before Android 8.
    private fun builder(context: Context, channel: String, name: String, importance: Int): Notification.Builder {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager(context).createNotificationChannel(
                NotificationChannel(channel, name, importance).apply {
                    enableVibration(importance == NotificationManager.IMPORTANCE_HIGH)
                },
            )
            Notification.Builder(context, channel)
        } else {
            Notification.Builder(context).apply {
                if (importance == NotificationManager.IMPORTANCE_HIGH) {
                    setPriority(Notification.PRIORITY_MAX)
                    setDefaults(Notification.DEFAULT_ALL)
                }
            }
        }
        val openApp = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        return builder.setSmallIcon(R.drawable.ic_shield).setContentIntent(openApp).setOngoing(true)
    }

    private fun action(context: Context, label: String, name: String): Notification.Action {
        val intent = Intent(context, NotificationActionReceiver::class.java).setAction(name)
        val pending = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        return Notification.Action.Builder(Icon.createWithResource(context, R.drawable.ic_shield), label, pending)
            .build()
    }
}

/** Passes notification button taps on to the Dart code. */
class NotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ALERT_ACTION -> ProtectionChannel.send("alertAction")
            TURN_OFF -> {
                ProtectionService.stop(context)
                ProtectionChannel.send("turnedOff")
            }
        }
    }

    companion object {
        const val ALERT_ACTION = "com.example.amaan.ALERT_ACTION"
        const val TURN_OFF = "com.example.amaan.TURN_OFF"
    }
}
