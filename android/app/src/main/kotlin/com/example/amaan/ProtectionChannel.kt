package com.example.amaan

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Connects the Dart ProtectionService class to the Android service and notifications. */
object ProtectionChannel {
    private var channel: MethodChannel? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "amaan/protection").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> result.success(ProtectionService.start(context))
                    "stop" -> {
                        ProtectionService.stop(context)
                        result.success(null)
                    }
                    "showAlert" -> {
                        Notifications.showAlert(
                            context,
                            call.argument<String>("title").orEmpty(),
                            call.argument<String>("text").orEmpty(),
                            call.argument<String>("button").orEmpty(),
                        )
                        result.success(null)
                    }
                    "clearAlert" -> {
                        Notifications.clearAlert(context)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    fun send(method: String) {
        channel?.invokeMethod(method, null)
    }
}
