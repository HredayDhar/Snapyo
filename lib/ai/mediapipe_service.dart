import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

enum PoseLandmarkKind {
  nose,
  leftEyeInner,
  leftEye,
  leftEyeOuter,
  rightEyeInner,
  rightEye,
  rightEyeOuter,
  leftEar,
  rightEar,
  mouthLeft,
  mouthRight,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftPinky,
  rightPinky,
  leftIndex,
  rightIndex,
  leftThumb,
  rightThumb,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
  leftHeel,
  rightHeel,
  leftFootIndex,
  rightFootIndex,
}

class PoseLandmarkData {
  final double x;
  final double y;
  final double z;
  final double visibility;

  const PoseLandmarkData({
    required this.x,
    required this.y,
    required this.z,
    required this.visibility,
  });

  factory PoseLandmarkData.fromJson(Map<Object?, Object?> json) {
    return PoseLandmarkData(
      x: _asDouble(json['x']),
      y: _asDouble(json['y']),
      z: _asDouble(json['z']),
      visibility: _asDouble(json['visibility'], 1),
    );
  }

  Map<String, Object?> toJson() {
    return {'x': x, 'y': y, 'z': z, 'visibility': visibility};
  }

  static double _asDouble(Object? value, [double fallback = 0]) {
    return value is num ? value.toDouble() : fallback;
  }
}

class MediaPipePoseResult {
  final Map<PoseLandmarkKind, PoseLandmarkData> landmarks;
  final Size imageSize;
  final int processingTimeMs;
  final String accelerationMode;
  final DateTime timestamp;

  const MediaPipePoseResult({
    required this.landmarks,
    required this.imageSize,
    required this.processingTimeMs,
    required this.accelerationMode,
    required this.timestamp,
  });

  bool get hasPose => landmarks.isNotEmpty;

  PoseLandmarkData? getLandmark(PoseLandmarkKind kind) => landmarks[kind];

  PoseLandmarkData? get nose => getLandmark(PoseLandmarkKind.nose);
  PoseLandmarkData? get leftEye => getLandmark(PoseLandmarkKind.leftEye);
  PoseLandmarkData? get rightEye => getLandmark(PoseLandmarkKind.rightEye);
  PoseLandmarkData? get leftEar => getLandmark(PoseLandmarkKind.leftEar);
  PoseLandmarkData? get rightEar => getLandmark(PoseLandmarkKind.rightEar);
  PoseLandmarkData? get leftShoulder =>
      getLandmark(PoseLandmarkKind.leftShoulder);
  PoseLandmarkData? get rightShoulder =>
      getLandmark(PoseLandmarkKind.rightShoulder);
  PoseLandmarkData? get leftElbow => getLandmark(PoseLandmarkKind.leftElbow);
  PoseLandmarkData? get rightElbow => getLandmark(PoseLandmarkKind.rightElbow);
  PoseLandmarkData? get leftWrist => getLandmark(PoseLandmarkKind.leftWrist);
  PoseLandmarkData? get rightWrist => getLandmark(PoseLandmarkKind.rightWrist);
  PoseLandmarkData? get leftHip => getLandmark(PoseLandmarkKind.leftHip);
  PoseLandmarkData? get rightHip => getLandmark(PoseLandmarkKind.rightHip);
  PoseLandmarkData? get leftKnee => getLandmark(PoseLandmarkKind.leftKnee);
  PoseLandmarkData? get rightKnee => getLandmark(PoseLandmarkKind.rightKnee);
  PoseLandmarkData? get leftAnkle => getLandmark(PoseLandmarkKind.leftAnkle);
  PoseLandmarkData? get rightAnkle => getLandmark(PoseLandmarkKind.rightAnkle);

  Map<String, Object?> toJson() {
    return {
      'processingTimeMs': processingTimeMs,
      'accelerationMode': accelerationMode,
      'landmarkCount': landmarks.length,
      'landmarks': landmarks.map(
        (kind, landmark) => MapEntry(kind.name, landmark.toJson()),
      ),
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class MediaPipeService {
  static const MethodChannel _channel = MethodChannel('snapyo/mediapipe_pose');

  final double minPoseDetectionConfidence;
  final double minPosePresenceConfidence;
  final double minTrackingConfidence;
  final int numPoses;

  bool _initialized = false;
  bool _modelAvailable = false;

  MediaPipeService({
    this.minPoseDetectionConfidence = 0.5,
    this.minPosePresenceConfidence = 0.5,
    this.minTrackingConfidence = 0.5,
    this.numPoses = 1,
  });

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    const modelAssetPath = 'assets/ai/pose_landmarker_lite.task';
    try {
      await rootBundle.load(modelAssetPath);
      _modelAvailable = true;
    } catch (_) {
      _modelAvailable = false;
      return;
    }

    await _channel.invokeMethod<void>('initialize', {
      'modelAsset': 'pose_landmarker_lite.task',
      'numPoses': numPoses,
      'minPoseDetectionConfidence': minPoseDetectionConfidence,
      'minPosePresenceConfidence': minPosePresenceConfidence,
      'minTrackingConfidence': minTrackingConfidence,
    });
  }

  Future<MediaPipePoseResult?> detectPose({
    required CameraImage image,
    required CameraDescription camera,
  }) async {
    await initialize();
    if (!_modelAvailable) {
      return null;
    }
    final startedAt = DateTime.now();
    final raw = await _channel.invokeMapMethod<Object?, Object?>('detectPose', {
      'width': image.width,
      'height': image.height,
      'format': _formatFor(image),
      'rotation': camera.sensorOrientation,
      'timestampMs': startedAt.millisecondsSinceEpoch,
      'planes': image.planes.map(_planePayload).toList(growable: false),
    });
    if (raw == null || raw['hasPose'] != true) {
      return null;
    }

    final landmarkValues = raw['landmarks'];
    if (landmarkValues is! List) {
      return null;
    }

    final landmarks = <PoseLandmarkKind, PoseLandmarkData>{};
    for (
      var index = 0;
      index < landmarkValues.length && index < PoseLandmarkKind.values.length;
      index += 1
    ) {
      final value = landmarkValues[index];
      if (value is Map) {
        landmarks[PoseLandmarkKind.values[index]] = PoseLandmarkData.fromJson(
          value.cast<Object?, Object?>(),
        );
      }
    }
    if (landmarks.isEmpty) return null;

    return MediaPipePoseResult(
      landmarks: landmarks,
      imageSize: Size(image.width.toDouble(), image.height.toDouble()),
      processingTimeMs: _asInt(raw['processingTimeMs']),
      accelerationMode: (raw['accelerationMode'] as String?) ?? 'cpu',
      timestamp: startedAt,
    );
  }

  Map<String, Object?> _planePayload(Plane plane) {
    return {
      'bytes': Uint8List.fromList(plane.bytes),
      'bytesPerRow': plane.bytesPerRow,
      'bytesPerPixel': plane.bytesPerPixel ?? 1,
    };
  }

  String _formatFor(CameraImage image) {
    switch (image.format.group) {
      case ImageFormatGroup.bgra8888:
        return 'bgra8888';
      case ImageFormatGroup.nv21:
        return 'nv21';
      case ImageFormatGroup.yuv420:
      default:
        return 'yuv420';
    }
  }

  int _asInt(Object? value) {
    return value is num ? value.round() : 0;
  }

  Future<void> close() async {
    if (!_initialized || !_modelAvailable) return;
    await _channel.invokeMethod<void>('close');
    _initialized = false;
    _modelAvailable = false;
  }
}
