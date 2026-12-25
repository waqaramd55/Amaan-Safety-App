package com.example.amaan

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

/**
 * Uses one Flutter engine that outlives the screen, so shake and voice detection
 * keep running while [ProtectionService] is on, even if the app is swiped away.
 */
class MainActivity : FlutterActivity() {

    override fun provideFlutterEngine(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        return cache.get(ENGINE_ID) ?: FlutterEngine(context.applicationContext).also {
            ProtectionChannel.attach(context.applicationContext, it.dartExecutor.binaryMessenger)
            cache.put(ENGINE_ID, it)
        }
    }

    override fun onDestroy() {
        val closing = isFinishing
        super.onDestroy()
        if (closing && !ProtectionService.isRunning) {
            val cache = FlutterEngineCache.getInstance()
            val engine = cache.get(ENGINE_ID) ?: return
            cache.remove(ENGINE_ID)
            ProtectionChannel.detach()
            engine.destroy()
        }
    }

    private companion object {
        const val ENGINE_ID = "amaan"
    }
}
