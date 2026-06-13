import 'dart:math' as math;
import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';

import 'coach_mode.dart';
import 'face_service.dart';
import 'mediapipe_service.dart';
import 'movenet_classifier.dart';
import 'pose_converter.dart';
import 'scene_service.dart';
import 'subject_service.dart';
import 'suggestion_engine.dart';

class AIController {
  static const int _processEveryNFrames = 3;
  static const int _minProcessingIntervalMs = 65;
  static const int _stablePoseFrameThreshold = 4;
  static const double _stablePoseMovementThreshold = 0.018;

  final MediaPipeService poseService;
  final MoveNetClassifier classifier;
  final FaceService faceService;
  final SceneService sceneService;

  bool _busy = false;
  int _frameCount = 0;
  int _lastProcessedMs = 0;
  int _lastSceneMs = 0;
  int _stablePoseFrames = 0;
  Map<PoseLandmarkKind, Offset>? _lastPoseSignature;
  SceneClassification _lastScene = SceneClassification.empty();

  AIController({
    MediaPipeService? poseService,
    MoveNetClassifier? classifier,
    FaceService? faceService,
    SceneService? sceneService,
  }) : poseService = poseService ?? MediaPipeService(),
       classifier = classifier ?? MoveNetClassifier(),
       faceService = faceService ?? FaceService(),
       sceneService = sceneService ?? SceneService();

  Future<AiFrameAnalysis?> processFrame({
    required CameraImage image,
    required CameraDescription camera,
    required CoachMode mode,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _frameCount += 1;
    if (_busy ||
        now - _lastProcessedMs < _minProcessingIntervalMs ||
        _frameCount % _processEveryNFrames != 0) {
      return null;
    }

    _busy = true;
    _lastProcessedMs = now;

    try {
      final poseFuture = poseService.detectPose(image: image, camera: camera);
      final faceFuture = faceService.detectFaces(image: image, camera: camera);
      final shouldClassifyScene = now - _lastSceneMs > 900;
      final sceneFuture = shouldClassifyScene
          ? sceneService.classify(image)
          : Future.value(_lastScene);

      final pose = await poseFuture;
      final face = await faceFuture;
      final scene = await sceneFuture;
      if (shouldClassifyScene) {
        _lastScene = scene;
        _lastSceneMs = now;
      }
      if (pose == null) {
        _resetPoseStability();
        return null;
      }
      final poseStable = _updatePoseStability(pose);

      final keypoints = PoseConverter.toMovenetKeypoints(pose);
      final faceBounds = face.primaryFace?.boundingBox;
      final faceSizeRatio = faceBounds == null
          ? 0.0
          : (faceBounds.width * faceBounds.height) /
                (pose.imageSize.width * pose.imageSize.height);
      final centerOffset = _centerOffset(faceBounds, pose.imageSize);
      final shoulderTilt = _shoulderTilt(pose);
      final lightingQuality = _lightingQuality(image);

      final classification = await classifier.classify(
        keypoints: keypoints,
        context: PoseClassifierContext(
          faceSizeRatio: faceSizeRatio,
          centerOffset: centerOffset,
          shoulderTilt: shoulderTilt,
          lightingQuality: lightingQuality / 100,
        ),
      );

      final subject = SubjectService.analyze(pose: pose, face: face);
      return SuggestionEngine.analyze(
        pose: pose,
        face: face,
        scene: scene,
        subject: subject,
        poseClassification: classification,
        frameSize: pose.imageSize,
        lightingQuality: lightingQuality,
        poseStable: poseStable,
        mode: mode,
      );
    } catch (_) {
      return null;
    } finally {
      _busy = false;
    }
  }

  double _centerOffset(Rect? bounds, Size frameSize) {
    if (bounds == null || frameSize.isEmpty) return 1;
    final frameCenter = Offset(frameSize.width / 2, frameSize.height / 2);
    final subjectCenter = bounds.center;
    final dx = (subjectCenter.dx - frameCenter.dx) / (frameSize.width / 2);
    final dy = (subjectCenter.dy - frameCenter.dy) / (frameSize.height / 2);
    return math.sqrt(dx * dx + dy * dy).clamp(0.0, 1.0);
  }

  double _shoulderTilt(MediaPipePoseResult pose) {
    final left = pose.leftShoulder;
    final right = pose.rightShoulder;
    if (left == null || right == null) return 0;
    final delta = (left.y - right.y).abs();
    final width = (left.x - right.x).abs().clamp(0.001, 1.0);
    return (delta / width).clamp(0.0, 1.0);
  }

  int _lightingQuality(CameraImage image) {
    if (image.planes.isEmpty) return 0;
    final bytes = image.planes.first.bytes;
    if (bytes.isEmpty) return 0;
    var sum = 0;
    var samples = 0;
    final step = (bytes.length / 1200).ceil().clamp(1, bytes.length);
    for (var index = 0; index < bytes.length; index += step) {
      sum += bytes[index];
      samples += 1;
    }
    if (samples == 0) return 0;
    final mean = sum / samples;
    if (mean >= 85 && mean <= 190) return 100;
    if (mean < 85) return (mean / 85 * 100).round().clamp(0, 100);
    return (100 * (1 - ((mean - 190) / 65).clamp(0.0, 1.0))).round().clamp(
      0,
      100,
    );
  }

  bool _updatePoseStability(MediaPipePoseResult pose) {
    final signature = _poseSignature(pose);
    if (signature.length < 4) {
      _resetPoseStability();
      return false;
    }

    final previous = _lastPoseSignature;
    _lastPoseSignature = signature;
    if (previous == null) {
      _stablePoseFrames = 0;
      return false;
    }

    var movementSum = 0.0;
    var comparisons = 0;
    for (final entry in signature.entries) {
      final previousPoint = previous[entry.key];
      if (previousPoint == null) continue;
      movementSum += (entry.value - previousPoint).distance;
      comparisons += 1;
    }

    if (comparisons < 4) {
      _stablePoseFrames = 0;
      return false;
    }

    final averageMovement = movementSum / comparisons;
    if (averageMovement <= _stablePoseMovementThreshold) {
      _stablePoseFrames += 1;
    } else {
      _stablePoseFrames = 0;
    }

    return _stablePoseFrames >= _stablePoseFrameThreshold;
  }

  Map<PoseLandmarkKind, Offset> _poseSignature(MediaPipePoseResult pose) {
    const tracked = [
      PoseLandmarkKind.nose,
      PoseLandmarkKind.leftShoulder,
      PoseLandmarkKind.rightShoulder,
      PoseLandmarkKind.leftHip,
      PoseLandmarkKind.rightHip,
      PoseLandmarkKind.leftWrist,
      PoseLandmarkKind.rightWrist,
    ];
    final points = <PoseLandmarkKind, Offset>{};
    for (final kind in tracked) {
      final landmark = pose.getLandmark(kind);
      if (landmark == null || landmark.visibility < 0.45) continue;
      points[kind] = Offset(landmark.x, landmark.y);
    }
    return points;
  }

  void _resetPoseStability() {
    _stablePoseFrames = 0;
    _lastPoseSignature = null;
  }

  Future<void> dispose() async {
    await poseService.close();
    await faceService.close();
    await sceneService.close();
    await classifier.close();
  }
}

typedef AiController = AIController;
