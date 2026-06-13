package com.example.snapyo

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.YuvImage
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.math.max

class MainActivity : FlutterActivity() {
    private val channelName = "snapyo/mediapipe_pose"
    private var poseLandmarker: PoseLandmarker? = null
    private var accelerationMode = "cpu"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialize" -> initialize(call, result)
                    "detectPose" -> detectPose(call, result)
                    "close" -> {
                        closeDetector()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initialize(call: MethodCall, result: MethodChannel.Result) {
        try {
            closeDetector()
            val modelName = call.argument<String>("modelAsset") ?: "pose_landmarker_lite.task"
            val modelPath = "flutter_assets/assets/ai/$modelName"
            val numPoses = call.argument<Int>("numPoses") ?: 1
            val minPoseDetectionConfidence =
                (call.argument<Double>("minPoseDetectionConfidence") ?: 0.5).toFloat()
            val minPosePresenceConfidence =
                (call.argument<Double>("minPosePresenceConfidence") ?: 0.5).toFloat()
            val minTrackingConfidence =
                (call.argument<Double>("minTrackingConfidence") ?: 0.5).toFloat()

            poseLandmarker = createLandmarker(
                modelPath = modelPath,
                delegate = Delegate.GPU,
                numPoses = numPoses,
                minPoseDetectionConfidence = minPoseDetectionConfidence,
                minPosePresenceConfidence = minPosePresenceConfidence,
                minTrackingConfidence = minTrackingConfidence,
            )
            accelerationMode = "gpu"
            result.success(null)
        } catch (gpuError: Throwable) {
            try {
                val modelName = call.argument<String>("modelAsset") ?: "pose_landmarker_lite.task"
                poseLandmarker = createLandmarker(
                    modelPath = "flutter_assets/assets/ai/$modelName",
                    delegate = Delegate.CPU,
                    numPoses = call.argument<Int>("numPoses") ?: 1,
                    minPoseDetectionConfidence =
                        (call.argument<Double>("minPoseDetectionConfidence") ?: 0.5).toFloat(),
                    minPosePresenceConfidence =
                        (call.argument<Double>("minPosePresenceConfidence") ?: 0.5).toFloat(),
                    minTrackingConfidence =
                        (call.argument<Double>("minTrackingConfidence") ?: 0.5).toFloat(),
                )
                accelerationMode = "cpu"
                result.success(null)
            } catch (cpuError: Throwable) {
                result.error("mediapipe_init_failed", cpuError.message, null)
            }
        }
    }

    private fun createLandmarker(
        modelPath: String,
        delegate: Delegate,
        numPoses: Int,
        minPoseDetectionConfidence: Float,
        minPosePresenceConfidence: Float,
        minTrackingConfidence: Float,
    ): PoseLandmarker {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath(modelPath)
            .setDelegate(delegate)
            .build()
        val options = PoseLandmarker.PoseLandmarkerOptions.builder()
            .setBaseOptions(baseOptions)
            .setRunningMode(RunningMode.VIDEO)
            .setNumPoses(numPoses)
            .setMinPoseDetectionConfidence(minPoseDetectionConfidence)
            .setMinPosePresenceConfidence(minPosePresenceConfidence)
            .setMinTrackingConfidence(minTrackingConfidence)
            .build()
        return PoseLandmarker.createFromOptions(this, options)
    }

    private fun detectPose(call: MethodCall, result: MethodChannel.Result) {
        val detector = poseLandmarker
        if (detector == null) {
            result.error("mediapipe_not_ready", "Pose landmarker is not initialized.", null)
            return
        }

        try {
            val width = call.argument<Int>("width") ?: 0
            val height = call.argument<Int>("height") ?: 0
            val format = call.argument<String>("format") ?: "yuv420"
            val rotation = call.argument<Int>("rotation") ?: 0
            val timestampMs = call.argument<Long>("timestampMs")
                ?: System.currentTimeMillis()
            val planes = call.argument<List<Map<String, Any>>>("planes") ?: emptyList()
            if (width <= 0 || height <= 0 || planes.isEmpty()) {
                result.success(mapOf("hasPose" to false))
                return
            }

            val startedAt = System.nanoTime()
            val bitmap = imageToBitmap(planes, width, height, format, rotation)
            val mpImage = BitmapImageBuilder(bitmap).build()
            val poseResult = detector.detectForVideo(mpImage, timestampMs)
            val poses = poseResult.landmarks()
            if (poses.isEmpty()) {
                result.success(mapOf("hasPose" to false))
                return
            }

            val landmarks = poses.first().map { landmark ->
                mapOf(
                    "x" to landmark.x().toDouble().coerceIn(0.0, 1.0),
                    "y" to landmark.y().toDouble().coerceIn(0.0, 1.0),
                    "z" to landmark.z().toDouble(),
                    "visibility" to landmark.visibility().orElse(1.0f).toDouble().coerceIn(0.0, 1.0),
                )
            }
            val processingMs = max(1L, (System.nanoTime() - startedAt) / 1_000_000L)
            result.success(
                mapOf(
                    "hasPose" to true,
                    "landmarks" to landmarks,
                    "processingTimeMs" to processingMs,
                    "accelerationMode" to accelerationMode,
                )
            )
        } catch (error: Throwable) {
            result.error("mediapipe_detect_failed", error.message, null)
        }
    }

    private fun imageToBitmap(
        planes: List<Map<String, Any>>,
        width: Int,
        height: Int,
        format: String,
        rotation: Int,
    ): Bitmap {
        val bitmap = if (format == "bgra8888") {
            bgraToBitmap(planes.first()["bytes"] as ByteArray, width, height)
        } else {
            val nv21 = if (format == "nv21" && planes.size == 1) {
                planes.first()["bytes"] as ByteArray
            } else {
                yuv420ToNv21(planes, width, height)
            }
            nv21ToBitmap(nv21, width, height)
        }
        if (rotation == 0) return bitmap
        val matrix = Matrix().apply { postRotate(rotation.toFloat()) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun nv21ToBitmap(bytes: ByteArray, width: Int, height: Int): Bitmap {
        val yuvImage = YuvImage(bytes, ImageFormat.NV21, width, height, null)
        val output = ByteArrayOutputStream()
        yuvImage.compressToJpeg(Rect(0, 0, width, height), 85, output)
        return BitmapFactory.decodeByteArray(output.toByteArray(), 0, output.size())
    }

    private fun bgraToBitmap(bytes: ByteArray, width: Int, height: Int): Bitmap {
        val pixels = IntArray(width * height)
        var sourceIndex = 0
        for (index in pixels.indices) {
            val b = bytes[sourceIndex].toInt() and 0xff
            val g = bytes[sourceIndex + 1].toInt() and 0xff
            val r = bytes[sourceIndex + 2].toInt() and 0xff
            val a = bytes[sourceIndex + 3].toInt() and 0xff
            pixels[index] = (a shl 24) or (r shl 16) or (g shl 8) or b
            sourceIndex += 4
        }
        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }

    private fun yuv420ToNv21(
        planes: List<Map<String, Any>>,
        width: Int,
        height: Int,
    ): ByteArray {
        val yPlane = planes[0]
        val uPlane = planes[1]
        val vPlane = planes[2]
        val yBytes = yPlane["bytes"] as ByteArray
        val uBytes = uPlane["bytes"] as ByteArray
        val vBytes = vPlane["bytes"] as ByteArray
        val yRowStride = yPlane["bytesPerRow"] as Int
        val uRowStride = uPlane["bytesPerRow"] as Int
        val vRowStride = vPlane["bytesPerRow"] as Int
        val uPixelStride = uPlane["bytesPerPixel"] as Int
        val vPixelStride = vPlane["bytesPerPixel"] as Int
        val nv21 = ByteArray(width * height + width * height / 2)

        var outputIndex = 0
        for (row in 0 until height) {
            val inputOffset = row * yRowStride
            System.arraycopy(yBytes, inputOffset, nv21, outputIndex, width)
            outputIndex += width
        }

        val chromaHeight = height / 2
        val chromaWidth = width / 2
        for (row in 0 until chromaHeight) {
            for (col in 0 until chromaWidth) {
                val vIndex = row * vRowStride + col * vPixelStride
                val uIndex = row * uRowStride + col * uPixelStride
                nv21[outputIndex++] = vBytes[vIndex]
                nv21[outputIndex++] = uBytes[uIndex]
            }
        }
        return nv21
    }

    private fun closeDetector() {
        poseLandmarker?.close()
        poseLandmarker = null
    }
}
