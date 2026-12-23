package com.chadalawada.parentconnect

import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOADS_CHANNEL = "com.chadalawada.parentconnect/downloads"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DOWNLOADS_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "savePdfToDownloads" -> {
                    val fileName = call.argument<String>("fileName")
                    val bytes = call.argument<ByteArray>("bytes")
                    val subFolder = call.argument<String>("subFolder") ?: "ChadalawadaEMSchool"

                    if (fileName.isNullOrBlank() || bytes == null || bytes.isEmpty()) {
                        result.error(
                            "INVALID_ARGS",
                            "File name and non-empty PDF bytes are required.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {
                        val saved = savePdfToDownloads(fileName, bytes, subFolder)
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error(
                            "SAVE_FAILED",
                            e.localizedMessage ?: "Failed to save PDF to Downloads.",
                            null
                        )
                    }
                }

                "openContentUri" -> {
                    val uriString = call.argument<String>("uri")
                    if (uriString.isNullOrBlank()) {
                        result.error("INVALID_URI", "URI is required.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val parsedUri = Uri.parse(uriString)
                        val intentUri = if (parsedUri.scheme == "file") {
                            val file = File(parsedUri.path ?: "")
                            FileProvider.getUriForFile(
                                this,
                                "${applicationContext.packageName}.fileprovider",
                                file
                            )
                        } else {
                            parsedUri
                        }
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(intentUri, "application/pdf")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error(
                            "OPEN_FAILED",
                            e.localizedMessage ?: "No PDF viewer app found on this device.",
                            null
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun savePdfToDownloads(
        fileName: String,
        bytes: ByteArray,
        subFolder: String
    ): Map<String, String> {
        val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // Android 10+ (API 29+): Use MediaStore.Downloads directly (no folder picker needed).
            val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$subFolder"
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                put(MediaStore.Downloads.RELATIVE_PATH, relativePath)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }

            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create MediaStore Downloads entry.")

            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Could not open Downloads output stream.")

                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)

                mapOf(
                    "uri" to uri.toString(),
                    "displayPath" to "Downloads/$subFolder/$safeName",
                    "fileName" to safeName
                )
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            // Android 7.0 – 9.0 (API 24–28): Direct write into public Downloads subfolder.
            @Suppress("DEPRECATION")
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS
            )
            val targetDir = File(downloadsDir, subFolder)
            if (!targetDir.exists()) {
                targetDir.mkdirs()
            }
            val outputFile = File(targetDir, safeName)
            FileOutputStream(outputFile).use { stream ->
                stream.write(bytes)
                stream.flush()
            }

            mapOf(
                "uri" to Uri.fromFile(outputFile).toString(),
                "displayPath" to "Downloads/$subFolder/$safeName",
                "fileName" to safeName
            )
        }
    }
}
