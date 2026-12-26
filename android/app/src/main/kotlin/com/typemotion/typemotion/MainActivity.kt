package com.typemotion.typemotion

import android.content.ContentValues
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.typemotion/media"
    }

    private val encoderExecutor = Executors.newSingleThreadExecutor()
    private var activeEncoder: Mp4VideoEncoder? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startMp4Export" -> handleStartMp4Export(call, result)
                    "appendMp4Frame" -> handleAppendMp4Frame(call, result)
                    "finishMp4Export" -> handleFinishMp4Export(result)
                    "cancelMp4Export" -> handleCancelMp4Export(result)
                    "validateMp4" -> handleValidateMp4(call, result)
                    "saveToGallery" -> handleSaveToGallery(call, result)
                    "getAvailableStorageBytes" -> handleGetAvailableStorageBytes(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleStartMp4Export(call: MethodCall, result: MethodChannel.Result) {
        val outputPath = call.argument<String>("outputPath")
        val width = call.argument<Int>("width") ?: 0
        val height = call.argument<Int>("height") ?: 0
        val fps = call.argument<Int>("fps") ?: 30
        val bitrate = call.argument<Int>("bitrate") ?: 6_000_000

        if (outputPath.isNullOrBlank() || width <= 0 || height <= 0) {
            result.error("INVALID_ARGS", "Invalid MP4 export parameters", null)
            return
        }

        encoderExecutor.execute {
            try {
                activeEncoder?.cancel()
                val enc = Mp4VideoEncoder(outputPath, width, height, fps, bitrate)
                enc.prepare()
                activeEncoder = enc
                runOnUiThread { result.success(true) }
            } catch (t: Throwable) {
                activeEncoder = null
                runOnUiThread {
                    result.error("ENCODER_INIT_FAILED", t.message ?: "Failed to initialize H.264 encoder", null)
                }
            }
        }
    }

    private fun handleAppendMp4Frame(call: MethodCall, result: MethodChannel.Result) {
        val rgbaBytes = call.argument<ByteArray>("rgbaBytes")
        val frameIndex = call.argument<Int>("frameIndex") ?: 0

        if (rgbaBytes == null) {
            result.error("INVALID_FRAME", "Missing RGBA frame data", null)
            return
        }

        encoderExecutor.execute {
            try {
                val enc = activeEncoder
                    ?: throw IllegalStateException("No active MP4 encoder session")
                enc.encodeFrame(rgbaBytes, frameIndex)
                runOnUiThread { result.success(true) }
            } catch (t: Throwable) {
                runOnUiThread {
                    result.error("ENCODE_FRAME_FAILED", t.message ?: "Failed to encode frame $frameIndex", null)
                }
            }
        }
    }

    private fun handleFinishMp4Export(result: MethodChannel.Result) {
        encoderExecutor.execute {
            try {
                val enc = activeEncoder
                    ?: throw IllegalStateException("No active MP4 encoder session")
                val sizeBytes = enc.finish()
                activeEncoder = null
                runOnUiThread { result.success(sizeBytes) }
            } catch (t: Throwable) {
                activeEncoder?.cancel()
                activeEncoder = null
                runOnUiThread {
                    result.error("ENCODER_FINISH_FAILED", t.message ?: "Failed to finalize MP4", null)
                }
            }
        }
    }

    private fun handleCancelMp4Export(result: MethodChannel.Result) {
        encoderExecutor.execute {
            try {
                activeEncoder?.cancel()
                activeEncoder = null
                runOnUiThread { result.success(true) }
            } catch (t: Throwable) {
                activeEncoder = null
                runOnUiThread { result.success(false) }
            }
        }
    }

    private fun handleValidateMp4(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (path.isNullOrBlank()) {
            result.error("INVALID_PATH", "Missing file path", null)
            return
        }
        encoderExecutor.execute {
            val file = File(path)
            if (!file.exists() || file.length() <= 0L) {
                runOnUiThread {
                    result.success(mapOf("valid" to false, "reason" to "Output file missing or empty"))
                }
                return@execute
            }

            val extractor = MediaExtractor()
            val retriever = MediaMetadataRetriever()
            try {
                extractor.setDataSource(path)
                var hasVideoTrack = false
                var trackWidth = 0
                var trackHeight = 0
                for (i in 0 until extractor.trackCount) {
                    val fmt = extractor.getTrackFormat(i)
                    val mime = fmt.getString(MediaFormat.KEY_MIME) ?: ""
                    if (mime.startsWith("video/")) {
                        hasVideoTrack = true
                        trackWidth = fmt.getInteger(MediaFormat.KEY_WIDTH)
                        trackHeight = fmt.getInteger(MediaFormat.KEY_HEIGHT)
                        break
                    }
                }

                retriever.setDataSource(path)
                val durationStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                val durationMs = durationStr?.toLongOrNull() ?: 0L
                val firstFrame = retriever.getFrameAtTime(0L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)

                val valid = hasVideoTrack && trackWidth > 0 && trackHeight > 0 && durationMs > 0 && firstFrame != null
                firstFrame?.recycle()

                runOnUiThread {
                    result.success(
                        mapOf(
                            "valid" to valid,
                            "width" to trackWidth,
                            "height" to trackHeight,
                            "durationMs" to durationMs,
                            "sizeBytes" to file.length(),
                            "reason" to if (valid) null else "Invalid video metadata or unreadable frames"
                        )
                    )
                }
            } catch (t: Throwable) {
                runOnUiThread {
                    result.success(mapOf("valid" to false, "reason" to (t.message ?: "Validation error")))
                }
            } finally {
                try { extractor.release() } catch (_: Throwable) {}
                try { retriever.release() } catch (_: Throwable) {}
            }
        }
    }

    private fun handleSaveToGallery(call: MethodCall, result: MethodChannel.Result) {
        val sourcePath = call.argument<String>("sourcePath")
        val displayName = call.argument<String>("displayName")
        val mimeType = call.argument<String>("mimeType") ?: "video/mp4"
        val isVideo = mimeType.startsWith("video/")

        if (sourcePath.isNullOrBlank() || displayName.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Missing sourcePath or displayName", null)
            return
        }

        encoderExecutor.execute {
            try {
                val srcFile = File(sourcePath)
                if (!srcFile.exists() || srcFile.length() == 0L) {
                    throw IllegalStateException("Source file missing or empty")
                }

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val collection = if (isVideo) {
                        MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    } else {
                        MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    }
                    val relativeDir = if (isVideo) {
                        "${Environment.DIRECTORY_MOVIES}/TypeMotion"
                    } else {
                        "${Environment.DIRECTORY_PICTURES}/TypeMotion"
                    }

                    val values = ContentValues().apply {
                        put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                        put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                        put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    }

                    val resolver = applicationContext.contentResolver
                    val uri = resolver.insert(collection, values)
                        ?: throw IllegalStateException("MediaStore insert returned null")

                    resolver.openOutputStream(uri)?.use { out ->
                        FileInputStream(srcFile).use { input ->
                            input.copyTo(out)
                        }
                    } ?: throw IllegalStateException("Failed to open MediaStore output stream")

                    val updateValues = ContentValues().apply {
                        put(MediaStore.MediaColumns.IS_PENDING, 0)
                    }
                    resolver.update(uri, updateValues, null, null)

                    runOnUiThread { result.success(uri.toString()) }
                } else {
                    val baseDir = Environment.getExternalStoragePublicDirectory(
                        if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
                    )
                    val targetDir = File(baseDir, "TypeMotion").apply { mkdirs() }
                    val destFile = File(targetDir, displayName)
                    srcFile.copyTo(destFile, overwrite = true)
                    runOnUiThread { result.success(destFile.absolutePath) }
                }
            } catch (t: Throwable) {
                runOnUiThread {
                    result.error("GALLERY_SAVE_FAILED", t.message ?: "Could not save to gallery", null)
                }
            }
        }
    }

    private fun handleGetAvailableStorageBytes(result: MethodChannel.Result) {
        try {
            val stat = StatFs(filesDir.absolutePath)
            result.success(stat.availableBytes)
        } catch (t: Throwable) {
            result.success(-1L)
        }
    }

    override fun onDestroy() {
        activeEncoder?.cancel()
        encoderExecutor.shutdownNow()
        super.onDestroy()
    }
}
