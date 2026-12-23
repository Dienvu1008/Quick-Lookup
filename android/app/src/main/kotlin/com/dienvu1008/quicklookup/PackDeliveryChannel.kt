package com.dienvu1008.quicklookup

import android.content.Context
import com.google.android.play.core.assetpacks.AssetPackManager
import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import com.google.android.play.core.assetpacks.AssetPackStateUpdateListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Play Asset Delivery for the dictionary packs (ADR 0004, spike S3).
 *
 * Methods on `ql/packs`: `locations(names)`, `states(names)`, `fetch(names)`,
 * `remove(name)`, `devPackDirectory()`. Events on `ql/packs/events`:
 * `{name, status, downloaded, total, error}` for every state change.
 * Status codes are `AssetPackStatus` values; Dart maps them.
 */
class PackDeliveryChannel(private val context: Context, messenger: BinaryMessenger) {
    private val manager: AssetPackManager = AssetPackManagerFactory.getInstance(context)
    private val methods = MethodChannel(messenger, "ql/packs")
    private val events = EventChannel(messenger, "ql/packs/events")
    private var listener: AssetPackStateUpdateListener? = null

    init {
        methods.setMethodCallHandler { call, result ->
            when (call.method) {
                "locations" -> {
                    val names = call.arguments<List<String>>() ?: emptyList()
                    val out = HashMap<String, String?>()
                    for (n in names) out[n] = manager.getPackLocation(n)?.assetsPath()
                    result.success(out)
                }
                "states" -> {
                    val names = call.arguments<List<String>>() ?: emptyList()
                    manager.getPackStates(names)
                        .addOnSuccessListener { states ->
                            val out = HashMap<String, Map<String, Any>>()
                            for ((k, v) in states.packStates()) {
                                out[k] = mapOf(
                                    "status" to v.status(),
                                    "downloaded" to v.bytesDownloaded(),
                                    "total" to v.totalBytesToDownload(),
                                    "error" to v.errorCode(),
                                )
                            }
                            result.success(out)
                        }
                        .addOnFailureListener { result.error("states", it.message, null) }
                }
                "fetch" -> {
                    val names = call.arguments<List<String>>() ?: emptyList()
                    manager.fetch(names)
                        .addOnSuccessListener { result.success(null) }
                        .addOnFailureListener { result.error("fetch", it.message, null) }
                }
                "remove" -> {
                    val name = call.arguments<String>() ?: ""
                    manager.removePack(name)
                        .addOnSuccessListener { result.success(null) }
                        .addOnFailureListener { result.error("remove", it.message, null) }
                }
                // Development only: packs pushed with adb (spike S6 layout).
                "devPackDirectory" ->
                    result.success(context.getExternalFilesDir(null)?.absolutePath?.plus("/packs"))
                else -> result.notImplemented()
            }
        }
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                val l = AssetPackStateUpdateListener { s ->
                    sink.success(mapOf(
                        "name" to s.name(),
                        "status" to s.status(),
                        "downloaded" to s.bytesDownloaded(),
                        "total" to s.totalBytesToDownload(),
                        "error" to s.errorCode(),
                    ))
                }
                listener = l
                manager.registerListener(l)
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { manager.unregisterListener(it) }
                listener = null
            }
        })
    }

    fun dispose() {
        listener?.let { manager.unregisterListener(it) }
        listener = null
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }
}
