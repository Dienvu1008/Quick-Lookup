package com.dienvu1008.quicklookup

import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The app's only Flutter activity. Text from other apps arrives through
 * [IntakeActivity] and the tile; it is passed to Dart on `ql/intake`:
 * `initial()` returns the request the activity was started with, `intake`
 * calls carry later ones, `toCaller()` sends the task back so the user
 * returns to the app they came from.
 */
class MainActivity : FlutterActivity() {
    private var packs: PackDeliveryChannel? = null
    private var intake: MethodChannel? = null
    private var pending: Map<String, Any?>? = null
    private var wantClipboard = false
    /** Package of the app the last text came from. */
    private var caller: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        receive(intent)
    }

    private fun receive(intent: Intent?) {
        if (intent?.action != IntakeActivity.ACTION_LOOKUP) return
        val origin = intent.getStringExtra(IntakeActivity.EXTRA_ORIGIN)
        caller = intent.getStringExtra(IntakeActivity.EXTRA_CALLER)?.takeIf { it != packageName }
        if (origin == "tile") {
            // Android 10+ allows the clipboard read only with the focus.
            wantClipboard = true
            return
        }
        send(mapOf(
            "origin" to origin,
            "text" to intent.getStringExtra(IntakeActivity.EXTRA_TEXT),
            "lang" to intent.getStringExtra(IntakeActivity.EXTRA_LANG)))
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus || !wantClipboard) return
        wantClipboard = false
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val clip = cm.primaryClip
        val text = if (clip != null && clip.itemCount > 0) {
            clip.getItemAt(0).coerceToText(this)?.toString()
        } else {
            null
        }
        send(mapOf("origin" to "clipboard", "text" to text?.take(IntakeActivity.MAX_CHARS)))
    }

    private fun send(request: Map<String, Any?>) {
        val c = intake
        if (c == null) pending = request else c.invokeMethod("intake", request)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        packs = PackDeliveryChannel(applicationContext, messenger)
        intake = MethodChannel(messenger, "ql/intake").also { c ->
            c.setMethodCallHandler { call, result ->
                when (call.method) {
                    "initial" -> {
                        result.success(pending)
                        pending = null
                    }
                    "toCaller" -> {
                        // Bring the other app's task forward, as its launcher icon
                        // would; moveTaskToBack alone showed the home screen.
                        val back = caller?.let { packageManager.getLaunchIntentForPackage(it) }
                        caller = null
                        if (back != null) {
                            startActivity(back.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        } else {
                            moveTaskToBack(true)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        packs?.dispose()
        packs = null
        intake?.setMethodCallHandler(null)
        intake = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
