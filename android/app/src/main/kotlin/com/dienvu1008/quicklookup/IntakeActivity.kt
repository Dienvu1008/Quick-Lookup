package com.dienvu1008.quicklookup

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * Receives text from other apps: the selection menu (`PROCESS_TEXT`), the
 * share sheet (`SEND`) and `quicklookup://lookup?q=…&lang=…` links. It has no
 * UI; it hands the text to [MainActivity] in the app's own task and finishes.
 *
 * Without it every selection-menu lookup created a new activity and a new
 * Flutter engine inside the calling app's task (spike S6, finding 6): about
 * 300 ms more, and a second dictionary opened next to the first.
 */
class IntakeActivity : Activity() {
    companion object {
        const val EXTRA_ORIGIN = "ql_origin"
        const val EXTRA_TEXT = "ql_text"
        const val EXTRA_LANG = "ql_lang"
        const val EXTRA_CALLER = "ql_caller"
        const val ACTION_LOOKUP = "com.dienvu1008.quicklookup.LOOKUP"
        const val ACTION_TILE = "com.dienvu1008.quicklookup.TILE"

        /** Text longer than this is cut before it reaches Dart. */
        const val MAX_CHARS = 1000

        /** Starts or brings forward the app's own task with a lookup. */
        fun deliver(context: Context, origin: String, text: String?, lang: String?,
                    caller: String? = null) {
            val i = Intent(context, MainActivity::class.java)
                .setAction(ACTION_LOOKUP)
                .putExtra(EXTRA_ORIGIN, origin)
                .putExtra(EXTRA_TEXT, text?.take(MAX_CHARS))
                .putExtra(EXTRA_LANG, lang?.take(35))
                .putExtra(EXTRA_CALLER, caller)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
            // MainActivity has an empty task affinity, so NEW_TASK alone would
            // start a further task each time; reuse the running one.
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val task = am.appTasks.firstOrNull {
                it.taskInfo.baseActivity?.className == MainActivity::class.java.name
            }
            if (task != null) {
                task.moveToFront()
                task.startActivity(context, i, null)
            } else {
                context.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val intent = intent
        // The app the text came from, to return to it on Back.
        val caller = referrer?.takeIf { it.scheme == "android-app" }?.host
        when (intent?.action) {
            Intent.ACTION_PROCESS_TEXT -> deliver(
                this, "selection",
                intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString(), null, caller)
            ACTION_TILE -> deliver(this, "tile", null, null)
            Intent.ACTION_SEND -> deliver(
                this, "share",
                intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString(), null, caller)
            Intent.ACTION_VIEW -> {
                // Untrusted input: only the two parameters are read, and Dart
                // validates them again.
                val data = intent.data
                if (data?.scheme == "quicklookup" && data.host == "lookup") {
                    deliver(this, "link", data.getQueryParameter("q"),
                        data.getQueryParameter("lang"), caller)
                }
            }
        }
        finish()
        overridePendingTransition(0, 0)
    }
}
