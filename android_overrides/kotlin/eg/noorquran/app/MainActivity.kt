package eg.noorquran.app

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * نفس AudioServiceActivity اللي بيحتاجه تشغيل الصوت في الخلفية، مع قناة صغيرة
 * بتربط عدّاد المسبحة بأداة الشاشة الرئيسية (قراءة/كتابة/فتح الشاشة).
 */
class MainActivity : AudioServiceActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        captureIntent(intent)
    }

    private fun captureIntent(incoming: Intent?) {
        if (incoming == null) return
        if (incoming.getStringExtra("screen") == "tasbih") {
            TasbihStore.markPendingOpen(this)
            incoming.removeExtra("screen")
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> {
                        val state = TasbihStore.read(this)
                        result.success(
                            mapOf(
                                "count" to state.count,
                                "goal" to state.goal,
                                "phrase" to state.phrase,
                                "lifetime" to state.lifetime
                            )
                        )
                    }
                    "write" -> {
                        TasbihStore.write(
                            this,
                            call.argument<Int>("count") ?: 0,
                            call.argument<Int>("goal") ?: TasbihStore.DEFAULT_GOAL,
                            call.argument<String>("phrase") ?: "",
                            call.argument<Int>("lifetime") ?: 0
                        )
                        TasbihWidgetProvider.refresh(this)
                        result.success(true)
                    }
                    "takePendingOpen" -> result.success(TasbihStore.consumePendingOpen(this))
                    else -> result.notImplemented()
                }
            }
    }

    companion object {
        private const val CHANNEL = "eg.noorquran/tasbih"
    }
}
