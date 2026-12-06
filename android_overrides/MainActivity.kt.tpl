package __PKG__

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * PDF / JSON فائلیں Downloads فولڈر میں محفوظ کرنا (saveToDownloads، Android 10 یا نئے پر)
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "attendance/files")
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> {
                    val name = call.argument<String>("name") ?: "file.pdf"
                    val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                    val mime = call.argument<String>("mime") ?: "application/pdf"
                    result.success(saveToDownloads(name, bytes, mime))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun saveToDownloads(name: String, bytes: ByteArray, mime: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        return try {
            val values = ContentValues()
            values.put(MediaStore.Downloads.DISPLAY_NAME, name)
            values.put(MediaStore.Downloads.MIME_TYPE, mime)
            values.put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            if (uri == null) {
                false
            } else {
                contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                true
            }
        } catch (e: Throwable) {
            false
        }
    }
}
