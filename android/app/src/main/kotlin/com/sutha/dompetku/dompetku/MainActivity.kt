package com.sutha.dompetku.dompetku

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val FILE_EXPORT_CHANNEL = "com.sutha.dompetku/file_export"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FILE_EXPORT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == "saveToDownloads") {
                val fileName = call.argument<String>("fileName")
                val content = call.argument<String>("content")
                val mimeType = call.argument<String>("mimeType") ?: "text/csv"

                if (fileName.isNullOrBlank() || content == null) {
                    result.error("INVALID_ARGS", "Nama file atau isi CSV kosong.", null)
                    return@setMethodCallHandler
                }

                try {
                    val saved = saveTextFileToDownloads(fileName, content, mimeType)
                    result.success(saved)
                } catch (e: Exception) {
                    result.error("SAVE_FAILED", e.message ?: "Gagal menyimpan ke Download.", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun saveTextFileToDownloads(
        fileName: String,
        content: String,
        mimeType: String,
    ): Map<String, String> {
        val bytes = content.toByteArray(Charsets.UTF_8)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore menolak pembuatan file.")

            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Tidak dapat membuka output stream.")

                val ready = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, ready, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }

            var actualName = fileName
            resolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
                    if (idx >= 0) {
                        actualName = cursor.getString(idx) ?: fileName
                    }
                }
            }

            return mapOf(
                "fileName" to actualName,
                "displayPath" to "Download/$actualName",
            )
        }

        @Suppress("DEPRECATION")
        val downloadsDir = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        if (!downloadsDir.exists()) {
            downloadsDir.mkdirs()
        }
        val targetFile = File(downloadsDir, fileName)
        targetFile.writeBytes(bytes)
        return mapOf(
            "fileName" to targetFile.name,
            "displayPath" to "Download/${targetFile.name}",
        )
    }
}
