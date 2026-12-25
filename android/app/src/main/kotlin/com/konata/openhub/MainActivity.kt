package com.konata.openhub

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.provider.OpenableColumns
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val downloadChannel = "openhub/download"
    private val pickerChannel = "openhub/picker"
    private var pendingPick: MethodChannel.Result? = null

    companion object {
        private const val PICK_REQUEST = 4321
        private const val MAX_BYTES = 5 * 1024 * 1024
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, downloadChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enqueue" -> {
                        val url = call.argument<String>("url")
                        val fileName = call.argument<String>("fileName") ?: "download.bin"
                        if (url.isNullOrBlank()) {
                            result.error("BAD_ARG", "url is empty", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(enqueueDownload(url, fileName))
                        } catch (e: Exception) {
                            result.error("DOWNLOAD_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(messenger, pickerChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFile" -> {
                        if (pendingPick != null) {
                            result.error("BUSY", "已有一个选择器在运行", null)
                            return@setMethodCallHandler
                        }
                        pendingPick = result
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "*/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        startActivityForResult(
                            Intent.createChooser(intent, "选择文件"),
                            PICK_REQUEST
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingPick
        pendingPick = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result?.success(null)
            return
        }
        try {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes == null) {
                result?.error("READ_FAILED", "无法读取文件", null)
                return
            }
            if (bytes.size > MAX_BYTES) {
                result?.error("TOO_LARGE", "文件超过 5MB，暂不支持", null)
                return
            }
            result?.success(
                mapOf(
                    "name" to displayName(uri),
                    "base64" to Base64.encodeToString(bytes, Base64.NO_WRAP),
                    "size" to bytes.size
                )
            )
        } catch (e: Exception) {
            result?.error("READ_FAILED", e.message, null)
        }
    }

    private fun displayName(uri: Uri): String {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (index >= 0 && cursor.moveToFirst()) {
                val name = cursor.getString(index)
                if (!name.isNullOrBlank()) return name
            }
        }
        return uri.lastPathSegment ?: "upload.bin"
    }

    /** 交给系统下载器：通知栏可见、存到公共 Download 目录 */
    private fun enqueueDownload(url: String, fileName: String): Long {
        val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        val request = DownloadManager.Request(Uri.parse(url)).apply {
            setTitle(fileName)
            setDescription("OpenHub 下载")
            setNotificationVisibility(
                DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED
            )
            setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, fileName)
            setAllowedOverMetered(true)
            setAllowedOverRoaming(true)
        }
        return manager.enqueue(request)
    }
}
