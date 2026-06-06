import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../../core/utils/image_converter.dart';

class PoseDetectorService {
  final PoseDetector _detector;

  PoseDetectorService()
    : _detector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
          model: PoseDetectionModel.base,
        ),
      );

  Future<Pose?> detectPose(CameraImage image, CameraDescription camera) async {
    final inputImage = ImageConverter.toInputImage(image, camera);
    final poses = await _detector.processImage(inputImage);
    return poses.isNotEmpty ? poses.first : null;
  }

  Future<void> close() async {
    await _detector.close();
  }
}
