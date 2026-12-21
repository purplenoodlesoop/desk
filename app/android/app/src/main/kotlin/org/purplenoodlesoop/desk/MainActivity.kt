package org.purplenoodlesoop.desk

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// desk's one activity, and the channel through which the app learns its
/// own build and its folders, and hands a newer release to the installer.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "desk/install")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "build" -> result.success(build())
                    "files" -> result.success(filesDir.path)
                    "cache" -> result.success(cacheDir.path)
                    "install" -> {
                        val path = call.arguments as? String
                        if (path == null) {
                            result.error("path", "no APK path given", null)
                        } else {
                            install(File(path))
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// The version code, which is the commit time the APK was built from.
    private fun build(): Long {
        val info = packageManager.getPackageInfo(packageName, 0)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
    }

    /// Opens the installer on [apk], or first the setting that lets desk
    /// install apps, where the owner has not allowed it yet.
    private fun install(apk: File) {
        if (!packageManager.canRequestPackageInstalls()) {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName"),
                ),
            )
            return
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.files", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }
}
