package net.e1547

import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

// This is a hack to prevent media_kit from hard-crashing the app
abstract class RetainedEngineActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        val cache = FlutterEngineCache.getInstance()
        if (!cache.contains(ENGINE_ID)) {
            val engine = FlutterEngine(applicationContext)
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint.createDefault()
            )
            cache.put(ENGINE_ID, engine)
        }
        super.onCreate(savedInstanceState)
    }

    override fun getCachedEngineId(): String = ENGINE_ID

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun finishAfterTransition() {
        moveTaskToBack(true)
    }

    private companion object {
        const val ENGINE_ID = "main"
    }
}
