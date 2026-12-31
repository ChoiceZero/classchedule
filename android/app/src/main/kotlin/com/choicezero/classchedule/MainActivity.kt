package com.choicezero.classchedule

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import kotlin.concurrent.thread

private const val SAVE_FILE = 1
private const val OPEN_FILE = 2
private const val MAX_FILE_BYTES = 1024 * 1024

class MainActivity : FlutterActivity() {
    // The file dialog that is open: who waits for it, and what to save.
    private var fileResult: MethodChannel.Result? = null
    private var fileText = ""

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The other side is lib/util/device.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "classchedule/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> result.success(info())
                    "open" -> result.success(open(call.arguments as String))
                    "saveFile" -> {
                        fileText = call.argument<String>("text")!!
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .setType("application/json")
                            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                        showFileDialog(intent, SAVE_FILE, result)
                    }
                    // Any type: many apps don't know that a file is JSON.
                    "openFile" -> showFileDialog(
                        Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"),
                        OPEN_FILE,
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun info(): Map<String, Any?> = mapOf(
        "version" to packageManager.getPackageInfo(packageName, 0).versionName,
        "android" to Build.VERSION.RELEASE,
        "accent" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getColor(android.R.color.system_accent1_600)
        } else {
            null
        },
    )

    private fun open(url: String): Boolean = try {
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        true
    } catch (_: ActivityNotFoundException) {
        false
    }

    private fun showFileDialog(intent: Intent, request: Int, result: MethodChannel.Result) {
        if (fileResult != null) {
            result.error("busy", "A file dialog is already open", null)
            return
        }
        fileResult = result
        try {
            @Suppress("DEPRECATION") // FlutterActivity has no newer way.
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), request)
        } catch (error: ActivityNotFoundException) {
            fileResult = null
            result.error("dialog", error.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_FILE && requestCode != OPEN_FILE) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        // Null if Android restarted the app while the dialog was open.
        val result = fileResult ?: return
        fileResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        val text = fileText
        // The file can be on a slow drive.
        thread {
            val answer: () -> Unit = try {
                if (requestCode == SAVE_FILE) {
                    write(uri, text)
                    ({ result.success(true) })
                } else {
                    val content = read(uri)
                    if (content == null) {
                        ({ result.error("size", "The file is over 1 MB", null) })
                    } else {
                        ({ result.success(content) })
                    }
                }
            } catch (error: Exception) {
                // The app that provides the file can throw anything, and
                // uncaught in a thread it would end this app.
                ({ result.error("file", error.message, null) })
            }
            runOnUiThread(answer)
        }
    }

    private fun write(uri: Uri, text: String) {
        // "wt" also shortens a longer file that is replaced.
        val stream = contentResolver.openOutputStream(uri, "wt") ?: throw IOException("No stream")
        stream.use { it.write(text.toByteArray()) }
    }

    /** Null if the file is too large. */
    private fun read(uri: Uri): String? {
        val stream = contentResolver.openInputStream(uri) ?: throw IOException("No stream")
        val bytes = ByteArray(MAX_FILE_BYTES + 1)
        var size = 0
        stream.use {
            while (size < bytes.size) {
                val count = it.read(bytes, size, bytes.size - size)
                if (count < 0) break
                size += count
            }
        }
        return if (size > MAX_FILE_BYTES) null else String(bytes, 0, size)
    }
}
