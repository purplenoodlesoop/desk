package org.purplenoodlesoop.desk

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// desk's one activity, and the channel through which the app learns its
/// own build and its folders, and hands a newer release to the installer.
class MainActivity : FlutterActivity() {
    private var picking: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "desk/install")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "build" -> result.success(build())
                    "files" -> result.success(filesDir.path)
                    "cache" -> result.success(cacheDir.path)
                    "pickImages" -> pickImages(result)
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

    /// Opens Android's photo picker; the chosen images are copied into the
    /// cache and their paths answered, or none when the owner backs out.
    private fun pickImages(result: MethodChannel.Result) {
        if (picking != null) {
            result.error("busy", "a pick is already open", null)
            return
        }
        picking = result
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Intent(MediaStore.ACTION_PICK_IMAGES).putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, 10)
        } else {
            Intent(Intent.ACTION_GET_CONTENT)
                .setType("image/*")
                .addCategory(Intent.CATEGORY_OPENABLE)
                .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        @Suppress("DEPRECATION")
        startActivityForResult(intent, PICK)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK) return
        val result = picking ?: return
        picking = null
        if (resultCode != RESULT_OK || data == null) {
            result.success(emptyList<String>())
            return
        }
        val clips = data.clipData
        val uris = if (clips != null) (0 until clips.itemCount).map { clips.getItemAt(it).uri } else listOfNotNull(data.data)
        result.success(uris.mapIndexedNotNull { index, uri -> copied(uri, index) })
    }

    private fun copied(uri: Uri, index: Int): String? = try {
        val extension = when (contentResolver.getType(uri)) {
            "image/jpeg" -> "jpg"
            "image/gif" -> "gif"
            "image/webp" -> "webp"
            else -> "png"
        }
        val out = File(cacheDir, "picked-${System.currentTimeMillis()}-$index.$extension")
        contentResolver.openInputStream(uri)?.use { input -> out.outputStream().use { input.copyTo(it) } }
        out.path
    } catch (error: Exception) {
        null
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

    private companion object {
        const val PICK = 7
    }
}
