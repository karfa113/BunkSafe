package com.example.attendance

import android.app.Activity
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Receives CSV files opened with (VIEW) or shared to (SEND) BunkSafe, and
 * opens the system file picker for an in-app import. Talks to Dart through
 * the `bunksafe/csv` method channel.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingUri: Uri? = null
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bunksafe/csv")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getIncomingCsv" -> {
                    val uri = pendingUri
                    pendingUri = null
                    result.success(uri?.let { copyToCache(it) })
                }
                "pickCsv" -> pickCsv(result)
                else -> result.notImplemented()
            }
        }
        pendingUri = csvUriFrom(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = csvUriFrom(intent) ?: return
        pendingUri = uri
        channel?.invokeMethod("csvReceived", null)
    }

    private fun pickCsv(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A file picker is already open.", null)
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf(
                    "text/csv",
                    "text/comma-separated-values",
                    "application/csv",
                    "application/vnd.ms-excel",
                    "text/plain"
                )
            )
        }
        startActivityForResult(intent, PICK_CSV_REQUEST)
    }

    @Deprecated("Deprecated in Android, kept for FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_CSV_REQUEST) return
        val result = pendingPick
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result?.success(null)
        } else {
            result?.success(copyToCache(uri))
        }
    }

    private fun csvUriFrom(intent: Intent?): Uri? {
        if (intent == null) return null
        return when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> {
                val clip = intent.clipData
                when {
                    clip != null && clip.itemCount > 0 -> clip.getItemAt(0).uri
                    else -> @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
                }
            }
            else -> null
        }
    }

    private fun copyToCache(uri: Uri): String? {
        return try {
            val file = File(cacheDir, "incoming_attendance.csv")
            contentResolver.openInputStream(uri)?.use { input ->
                file.outputStream().use { output -> input.copyTo(output) }
            }
            file.absolutePath
        } catch (_: Exception) {
            null
        }
    }

    private companion object {
        const val PICK_CSV_REQUEST = 4711
    }
}
