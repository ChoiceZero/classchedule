package com.choicezero.classchedule

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The other side is lib/util/device.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "classchedule/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> result.success(info())
                    "open" -> result.success(open(call.arguments as String))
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
}
