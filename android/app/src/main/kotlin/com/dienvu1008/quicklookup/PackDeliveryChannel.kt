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
                // One request per pack: a single name that is not in this build
                // makes getPackStates fail for the whole list (found on device,
                // 2026-12-24). Such packs are reported with status -1.
                "states" -> {
                    val names = call.arguments<List<String>>() ?: emptyList()
                    val out = HashMap<String, Map<String, Any>>()
                    if (names.isEmpty()) {
                        result.success(out)
                        return@setMethodCallHandler
                    }
                    var pending = names.size
                    fun done() {
                        pending -= 1
                        if (pending == 0) result.success(out)
                    }
                    for (n in names) {
                        manager.getPackStates(listOf(n))
                            .addOnSuccessListener { states ->
                                val v = states.packStates()[n]
                                out[n] = if (v == null) mapOf("status" to NOT_IN_BUILD) else mapOf(
                                    "status" to v.status(),
                                    "downloaded" to v.bytesDownloaded(),
                                    "total" to v.totalBytesToDownload(),
                                    "error" to v.errorCode(),
                                )
                                done()
                            }
                            .addOnFailureListener {
                                out[n] = mapOf("status" to NOT_IN_BUILD)
                                done()
                            }
                    }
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

    companion object {
        /** Status for an asset pack that this build does not contain. */
        const val NOT_IN_BUILD = -1
    }

    fun dispose() {
        listener?.let { manager.unregisterListener(it) }
        listener = null
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }
}
