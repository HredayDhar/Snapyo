import Flutter
import MediaPipeTasksVision
import UIKit

final class MediaPipePosePlugin: NSObject, FlutterPlugin {
  private var landmarker: PoseLandmarker?
  private var accelerationMode = "cpu"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "snapyo/mediapipe_pose",
      binaryMessenger: registrar.messenger()
    )
    let instance = MediaPipePosePlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "initialize":
      initialize(call, result: result)
    case "detectPose":
      detectPose(call, result: result)
    case "close":
      landmarker = nil
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func initialize(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result(FlutterError(code: "bad_args", message: "Missing MediaPipe options.", details: nil))
      return
    }

    let modelName = args["modelAsset"] as? String ?? "pose_landmarker_lite.task"
    guard let modelPath = Bundle.main.path(
      forResource: modelName,
      ofType: nil,
      inDirectory: "flutter_assets/assets/ai"
    ) else {
      result(FlutterError(code: "model_missing", message: "\(modelName) was not found.", details: nil))
      return
    }

    do {
      landmarker = try makeLandmarker(modelPath: modelPath, args: args, useGpu: true)
      accelerationMode = "gpu"
      result(nil)
    } catch {
      do {
        landmarker = try makeLandmarker(modelPath: modelPath, args: args, useGpu: false)
        accelerationMode = "cpu"
        result(nil)
      } catch {
        result(FlutterError(code: "mediapipe_init_failed", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func makeLandmarker(
    modelPath: String,
    args: [String: Any],
    useGpu: Bool
  ) throws -> PoseLandmarker {
    let baseOptions = BaseOptions()
    baseOptions.modelAssetPath = modelPath
    baseOptions.delegate = useGpu ? .GPU : .CPU

    let options = PoseLandmarkerOptions()
    options.baseOptions = baseOptions
    options.runningMode = .video
    options.numPoses = args["numPoses"] as? Int ?? 1
    options.minPoseDetectionConfidence =
      Float(args["minPoseDetectionConfidence"] as? Double ?? 0.5)
    options.minPosePresenceConfidence =
      Float(args["minPosePresenceConfidence"] as? Double ?? 0.5)
    options.minTrackingConfidence =
      Float(args["minTrackingConfidence"] as? Double ?? 0.5)
    return try PoseLandmarker(options: options)
  }

  private func detectPose(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let landmarker else {
      result(FlutterError(code: "mediapipe_not_ready", message: "Pose landmarker is not initialized.", details: nil))
      return
    }
    guard
      let args = call.arguments as? [String: Any],
      let planes = args["planes"] as? [[String: Any]],
      let firstPlane = planes.first,
      let bytes = firstPlane["bytes"] as? FlutterStandardTypedData,
      let width = args["width"] as? Int,
      let height = args["height"] as? Int
    else {
      result(["hasPose": false])
      return
    }

    let rotation = args["rotation"] as? Int ?? 0
    let timestampMs = args["timestampMs"] as? Int ?? Int(Date().timeIntervalSince1970 * 1000)

    do {
      let startedAt = CACurrentMediaTime()
      guard let image = makeImage(
        data: bytes.data,
        width: width,
        height: height,
        bytesPerRow: firstPlane["bytesPerRow"] as? Int ?? width * 4,
        rotation: rotation
      ) else {
        result(["hasPose": false])
        return
      }

      let mpImage = try MPImage(uiImage: image)
      let poseResult = try landmarker.detect(
        videoFrame: mpImage,
        timestampInMilliseconds: timestampMs
      )
      guard let pose = poseResult.landmarks.first else {
        result(["hasPose": false])
        return
      }

      let landmarks = pose.map { landmark -> [String: Double] in
        [
          "x": Double(landmark.x).clamped(to: 0...1),
          "y": Double(landmark.y).clamped(to: 0...1),
          "z": Double(landmark.z),
          "visibility": Double(landmark.visibility?.floatValue ?? 1).clamped(to: 0...1),
        ]
      }
      let processingMs = max(1, Int((CACurrentMediaTime() - startedAt) * 1000))
      result([
        "hasPose": true,
        "landmarks": landmarks,
        "processingTimeMs": processingMs,
        "accelerationMode": accelerationMode,
      ])
    } catch {
      result(FlutterError(code: "mediapipe_detect_failed", message: error.localizedDescription, details: nil))
    }
  }

  private func makeImage(
    data: Data,
    width: Int,
    height: Int,
    bytesPerRow: Int,
    rotation: Int
  ) -> UIImage? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard
      let provider = CGDataProvider(data: data as CFData),
      let cgImage = CGImage(
        width: width,
        height: height,
        bitsPerComponent: 8,
        bitsPerPixel: 32,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGBitmapInfo(
          rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
            | CGBitmapInfo.byteOrder32Little.rawValue
        ),
        provider: provider,
        decode: nil,
        shouldInterpolate: false,
        intent: .defaultIntent
      )
    else {
      return nil
    }

    let orientation: UIImage.Orientation
    switch rotation {
    case 90:
      orientation = .right
    case 180:
      orientation = .down
    case 270:
      orientation = .left
    default:
      orientation = .up
    }
    return UIImage(cgImage: cgImage, scale: 1, orientation: orientation)
  }
}

private extension Comparable {
  func clamped(to range: ClosedRange<Self>) -> Self {
    min(max(self, range.lowerBound), range.upperBound)
  }
}
