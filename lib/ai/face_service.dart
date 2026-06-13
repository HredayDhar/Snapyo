import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:snapyo/core/utils/image_converter.dart';

class FaceAnalysisResult {
  final List<FaceDetectionValue> faces;
  final Size imageSize;
  final InputImageRotation rotation;
  final DateTime timestamp;

  const FaceAnalysisResult({
    required this.faces,
    required this.imageSize,
    required this.rotation,
    required this.timestamp,
  });

  FaceDetectionValue? get primaryFace => faces.isEmpty ? null : faces.first;
  bool get hasFace => faces.isNotEmpty;
}

class FaceDetectionValue {
  final Rect boundingBox;
  final double? yaw;
  final double? pitch;
  final double? roll;
  final double? leftEyeOpenProbability;
  final double? rightEyeOpenProbability;
  final double? smileProbability;
  final int? trackingId;

  const FaceDetectionValue({
    required this.boundingBox,
    required this.yaw,
    required this.pitch,
    required this.roll,
    required this.leftEyeOpenProbability,
    required this.rightEyeOpenProbability,
    required this.smileProbability,
    required this.trackingId,
  });

  Map<String, Object?> toJson() {
    return {
      'boundingBox': {
        'left': boundingBox.left,
        'top': boundingBox.top,
        'right': boundingBox.right,
        'bottom': boundingBox.bottom,
        'width': boundingBox.width,
        'height': boundingBox.height,
      },
      'yaw': yaw,
      'pitch': pitch,
      'roll': roll,
      'leftEyeOpenProbability': leftEyeOpenProbability,
      'rightEyeOpenProbability': rightEyeOpenProbability,
      'smileProbability': smileProbability,
      'trackingId': trackingId,
    };
  }
}

class FaceService {
  final FaceDetector _detector;

  FaceService()
    : _detector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          enableLandmarks: true,
          enableTracking: true,
          performanceMode: FaceDetectorMode.fast,
          minFaceSize: 0.12,
        ),
      );

  Future<FaceAnalysisResult> detectFaces({
    required CameraImage image,
    required CameraDescription camera,
  }) async {
    final inputImage = ImageConverter.toInputImage(image, camera);
    final faces = await _detector.processImage(inputImage);

    return FaceAnalysisResult(
      faces: faces.map(_mapFace).toList(growable: false),
      imageSize: ImageConverter.imageSize(image),
      rotation: ImageConverter.rotation(camera),
      timestamp: DateTime.now(),
    );
  }

  FaceDetectionValue _mapFace(Face face) {
    return FaceDetectionValue(
      boundingBox: face.boundingBox,
      yaw: face.headEulerAngleY,
      pitch: face.headEulerAngleX,
      roll: face.headEulerAngleZ,
      leftEyeOpenProbability: face.leftEyeOpenProbability,
      rightEyeOpenProbability: face.rightEyeOpenProbability,
      smileProbability: face.smilingProbability,
      trackingId: face.trackingId,
    );
  }

  Future<void> close() async {
    await _detector.close();
  }
}
