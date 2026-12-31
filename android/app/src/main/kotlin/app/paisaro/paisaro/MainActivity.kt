package app.paisaro.paisaro

import io.flutter.embedding.android.FlutterFragmentActivity
import android.app.ActivityManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.net.Uri
import android.app.Activity
import android.content.Intent
import java.io.ByteArrayOutputStream

private class DocumentTooLarge : java.io.IOException()

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android can snapshot the last frame before Flutter paints its cover.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        } else {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private data class PendingSave(val bytes: ByteArray, val result: MethodChannel.Result)
    private var pendingSave: PendingSave? = null
    private val saveRequest = 0x5041

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val pending = pendingSave ?: return
        val uri = data?.data
        if (resultCode == Activity.RESULT_CANCELED) {
            pendingSave = null
            pending.result.success(null)
            return
        }
        if (resultCode != Activity.RESULT_OK || uri == null || uri.scheme != "content") {
            pendingSave = null
            pending.result.error("document_write", "No writable document was returned.", null)
            return
        }
        Thread {
            try {
                contentResolver.openOutputStream(uri, "wt")?.use { output ->
                    output.write(pending.bytes)
                    output.flush()
                } ?: throw java.io.IOException("Document unavailable")
                // Verify the provider's actual bytes, not merely a successful
                // picker callback. Retain the full content URI for Dart too.
                contentResolver.openInputStream(uri)?.use { input ->
                    val buffer = ByteArray(65536)
                    var offset = 0
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        if (offset + count > pending.bytes.size) throw java.io.IOException("Incomplete write")
                        for (i in 0 until count) {
                            if (buffer[i] != pending.bytes[offset + i]) throw java.io.IOException("Integrity failed")
                        }
                        offset += count
                    }
                    if (offset != pending.bytes.size) throw java.io.IOException("Incomplete write")
                } ?: throw java.io.IOException("Document unavailable")
                runOnUiThread {
                    if (pendingSave === pending) {
                        pendingSave = null
                        pending.result.success(uri.toString())
                    }
                }
            } catch (_: Exception) {
                runOnUiThread {
                    if (pendingSave === pending) {
                        pendingSave = null
                        pending.result.error("document_write", "Unable to write and verify this document.", null)
                    }
                }
            }
        }.start()
    }

    override fun onDestroy() {
        pendingSave?.result?.error("document_write", "Document operation interrupted.", null)
        pendingSave = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.paisaro/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "isLowRamDevice") {
                    val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    result.success(manager.isLowRamDevice)
                } else if (call.method == "filesDirectory") {
                    result.success(filesDir.absolutePath)
                } else if (call.method == "saveDocument") {
                    val bytes = call.argument<ByteArray>("bytes")
                    val name = call.argument<String>("fileName")
                    if (pendingSave != null) {
                        result.error("document_busy", "A document operation is already active.", null)
                    } else if (bytes == null || bytes.isEmpty() || bytes.size > 64 * 1024 * 1024 || name.isNullOrBlank()) {
                        result.error("document_write", "The document is empty or too large.", null)
                    } else {
                        pendingSave = PendingSave(bytes, result)
                        try {
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/octet-stream"
                                putExtra(Intent.EXTRA_TITLE, name)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                            }
                            startActivityForResult(intent, saveRequest)
                        } catch (_: Exception) {
                            pendingSave = null
                            result.error("document_write", "Unable to open the document picker.", null)
                        }
                    }
                } else if (call.method == "readDocument") {
                    val raw = call.argument<String>("uri")
                    val maxBytes = (call.argument<Int>("maxBytes") ?: 64 * 1024 * 1024)
                        .coerceIn(1, 64 * 1024 * 1024)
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
                                        if (count > maxBytes - total) throw DocumentTooLarge()
                                        total += count
                                        out.write(buffer, 0, count)
                                    }
                                    out.toByteArray()
                                } ?: throw java.io.IOException("Document unavailable")
                                runOnUiThread { result.success(bytes) }
                            } catch (_: DocumentTooLarge) {
                                runOnUiThread { result.error("document_size", "Document too large.", null) }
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
