import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:snapyo/core/utils/image_converter.dart';

class PoseAnalysisResult {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;
  final DateTime timestamp;

  const PoseAnalysisResult({
    required this.poses,
    required this.imageSize,
    required this.rotation,
    required this.timestamp,
  });

  Pose? get primaryPose => poses.isEmpty ? null : poses.first;
  bool get hasPose => poses.isNotEmpty;
}

class PoseService {
  final PoseDetector _detector;

  PoseService({PoseDetectionModel model = PoseDetectionModel.base})
    : _detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
          model: model,
        ),
      );

  Future<PoseAnalysisResult> detectPoses({
    required CameraImage image,
    required CameraDescription camera,
  }) async {
    final inputImage = ImageConverter.toInputImage(image, camera);
    final poses = await _detector.processImage(inputImage);

    return PoseAnalysisResult(
      poses: poses,
      imageSize: ImageConverter.imageSize(image),
      rotation: ImageConverter.rotation(camera),
      timestamp: DateTime.now(),
    );
  }

  Future<void> close() async {
    await _detector.close();
  }
}
