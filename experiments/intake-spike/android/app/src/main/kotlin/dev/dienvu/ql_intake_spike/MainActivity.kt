package dev.dienvu.ql_intake_spike

import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Spike S6: turns share, PROCESS_TEXT, deep-link and tile intents into
 *  lookup requests for Dart. Timestamps use SystemClock.uptimeMillis. */
class MainActivity : FlutterActivity() {
    companion object {
        const val ACTION_TILE = "dev.dienvu.ql.TILE"
        const val EXTRA_T0 = "ql_t0"
        val processStart = SystemClock.uptimeMillis()
    }

    private var channel: MethodChannel? = null
    private var pending: Map<String, Any?>? = null
    private var wantClipboard = false

    private fun describe(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val now = SystemClock.uptimeMillis()
        val t0 = intent.getLongExtra(EXTRA_T0, now)
        return when (intent.action) {
            Intent.ACTION_SEND -> mapOf(
                "origin" to "share",
                "text" to intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString(),
                "t0" to t0)
            Intent.ACTION_PROCESS_TEXT -> mapOf(
                "origin" to "processText",
                "text" to intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString(),
                "readOnly" to intent.getBooleanExtra(Intent.EXTRA_PROCESS_TEXT_READONLY, false),
                "caller" to (callingPackage ?: referrer?.toString()),
                "t0" to t0)
            Intent.ACTION_VIEW -> mapOf(
                "origin" to "deepLink",
                "text" to intent.data?.getQueryParameter("q"),
                "lang" to intent.data?.getQueryParameter("lang"),
                "t0" to t0)
            ACTION_TILE -> {
                wantClipboard = true
                null // answered in onWindowFocusChanged
            }
            else -> null
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.i("SPIKE", "onCreate ${intent?.action} processAge=${SystemClock.uptimeMillis() - processStart} ms")
        pending = describe(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        Log.i("SPIKE", "onNewIntent ${intent.action}")
        describe(intent)?.let { send(it) }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && wantClipboard) {
            wantClipboard = false
            val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val clip = cm.primaryClip
            val text = if (clip != null && clip.itemCount > 0) clip.getItemAt(0).coerceToText(this)?.toString() else null
            send(mapOf("origin" to "tileClipboard", "text" to text,
                "hasClip" to cm.hasPrimaryClip(), "t0" to intent.getLongExtra(EXTRA_T0, SystemClock.uptimeMillis())))
        }
    }

    private fun send(m: Map<String, Any?>) {
        val c = channel
        if (c == null) pending = m else c.invokeMethod("intake", m)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val c = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ql/intake")
        channel = c
        c.setMethodCallHandler { call, result ->
            when (call.method) {
                "initial" -> { result.success(pending); pending = null }
                "now" -> result.success(SystemClock.uptimeMillis())
                "packDir" -> result.success(getExternalFilesDir(null)?.absolutePath + "/packs")
                "log" -> { Log.i("SPIKE", call.arguments as String); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }
}
