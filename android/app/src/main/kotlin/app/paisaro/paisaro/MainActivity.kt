package app.paisaro.paisaro

import io.flutter.embedding.android.FlutterFragmentActivity
import android.app.ActivityManager
import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.net.Uri
import java.io.ByteArrayOutputStream

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.paisaro/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "isLowRamDevice") {
                    val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    result.success(manager.isLowRamDevice)
                } else if (call.method == "filesDirectory") {
                    result.success(filesDir.absolutePath)
                } else if (call.method == "readDocument") {
                    val raw = call.argument<String>("uri")
                    if (raw == null || Uri.parse(raw).scheme != "content") {
                        result.error("invalid_uri", "Select a document again.", null)
                    } else {
                        Thread {
                            try {
                                val bytes = contentResolver.openInputStream(Uri.parse(raw))?.use { input ->
                                    val out = ByteArrayOutputStream()
                                    val buffer = ByteArray(65536)
                                    var total = 0
                                    while (true) {
                                        val count = input.read(buffer)
                                        if (count < 0) break
                                        total += count
                                        if (total > 64 * 1024 * 1024) throw java.io.IOException("Document too large")
                                        out.write(buffer, 0, count)
                                    }
                                    out.toByteArray()
                                } ?: throw java.io.IOException("Document unavailable")
                                runOnUiThread { result.success(bytes) }
                            } catch (_: Exception) {
                                runOnUiThread { result.error("document_read", "Unable to read the selected document.", null) }
                            }
                        }.start()
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
