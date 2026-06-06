import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

extension PoseLandmarkConfidence on PoseLandmark {
  bool get isReliable => likelihood > 0.5;
}

extension PoseExtensions on Pose {
  PoseLandmark? get nose => landmarks[PoseLandmarkType.nose];
  PoseLandmark? get leftShoulder => landmarks[PoseLandmarkType.leftShoulder];
  PoseLandmark? get rightShoulder => landmarks[PoseLandmarkType.rightShoulder];
  PoseLandmark? get leftHip => landmarks[PoseLandmarkType.leftHip];
  PoseLandmark? get rightHip => landmarks[PoseLandmarkType.rightHip];
}
