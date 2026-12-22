package dev.dienvu.ql_pad_spike

import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Spike S3: exposes Play Asset Delivery to Dart (locations, fetch, states). */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val manager = AssetPackManagerFactory.getInstance(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ql/pad")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "locations" -> {
                        val names = call.arguments<List<String>>() ?: emptyList()
                        val out = HashMap<String, String?>()
                        for (n in names) out[n] = manager.getPackLocation(n)?.assetsPath()
                        result.success(out)
                    }
                    "fetch" -> {
                        val names = call.arguments<List<String>>() ?: emptyList()
                        manager.fetch(names)
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("fetch", it.toString(), null) }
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
                            .addOnFailureListener { result.error("states", it.toString(), null) }
                    }
                    "remove" -> {
                        val name = call.arguments<String>()!!
                        manager.removePack(name)
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("remove", it.toString(), null) }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
