import 'package:snapyo/ai/mediapipe_service.dart';

class NormalizedKeypoint {
  final double x;
  final double y;
  final double z;
  final double visibility;

  const NormalizedKeypoint({
    required this.x,
    required this.y,
    required this.z,
    required this.visibility,
  });

  Map<String, Object?> toJson() {
    return {'x': x, 'y': y, 'z': z, 'visibility': visibility};
  }
}

class PoseConverter {
  const PoseConverter._();

  static List<NormalizedKeypoint> toMovenetKeypoints(MediaPipePoseResult pose) {
    return [
      _fromPose(pose, PoseLandmarkKind.nose),
      _fromPose(pose, PoseLandmarkKind.leftEye),
      _fromPose(pose, PoseLandmarkKind.rightEye),
      _fromPose(pose, PoseLandmarkKind.leftEar),
      _fromPose(pose, PoseLandmarkKind.rightEar),
      _fromPose(pose, PoseLandmarkKind.leftShoulder),
      _fromPose(pose, PoseLandmarkKind.rightShoulder),
      _fromPose(pose, PoseLandmarkKind.leftElbow),
      _fromPose(pose, PoseLandmarkKind.rightElbow),
      _fromPose(pose, PoseLandmarkKind.leftWrist),
      _fromPose(pose, PoseLandmarkKind.rightWrist),
      _fromPose(pose, PoseLandmarkKind.leftHip),
      _fromPose(pose, PoseLandmarkKind.rightHip),
      _fromPose(pose, PoseLandmarkKind.leftKnee),
      _fromPose(pose, PoseLandmarkKind.rightKnee),
      _fromPose(pose, PoseLandmarkKind.leftAnkle),
      _fromPose(pose, PoseLandmarkKind.rightAnkle),
    ];
  }

  static NormalizedKeypoint _fromPose(
    MediaPipePoseResult pose,
    PoseLandmarkKind kind,
  ) {
    final landmark = pose.getLandmark(kind);
    if (landmark == null) {
      return const NormalizedKeypoint(x: 0, y: 0, z: 0, visibility: 0);
    }
    return NormalizedKeypoint(
      x: landmark.x.clamp(0.0, 1.0),
      y: landmark.y.clamp(0.0, 1.0),
      z: landmark.z,
      visibility: landmark.visibility.clamp(0.0, 1.0),
    );
  }
}
