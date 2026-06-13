import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

enum AutoCaptureUiState { idle, perfectShotDetected, capturing, captureFailed }

class AutoCaptureEvent {
  final AutoCaptureUiState state;
  final String message;

  const AutoCaptureEvent._(this.state, this.message);

  const AutoCaptureEvent.perfectShotDetected()
    : this._(AutoCaptureUiState.perfectShotDetected, 'Perfect Shot Detected');

  const AutoCaptureEvent.capturing()
    : this._(AutoCaptureUiState.capturing, 'Capturing...');

  const AutoCaptureEvent.captureFailed()
    : this._(AutoCaptureUiState.captureFailed, 'Capture failed');
}

class AutoCaptureManager {
  static const _cooldown = Duration(seconds: 4);
  static const _requiredStableDuration = Duration(seconds: 2);
  static const _stableMovementThreshold = 0.018;
  static const _bufferLimit = 18;

  final List<Map<PoseLandmarkKind, Offset>> _stabilityBuffer = [];

  bool _captureInProgress = false;
  DateTime? _stableSince;
  DateTime? _lastCaptureAt;

  bool get captureInProgress => _captureInProgress;

  Future<AutoCaptureEvent?> evaluateAndCapture({
    required AiFrameAnalysis analysis,
    required CameraController controller,
    required Future<void> Function(CameraController controller) capture,
    required void Function(AutoCaptureEvent event) onEvent,
  }) async {
    if (!_canAttemptCapture(analysis, controller)) {
      _resetStabilityIfNeeded(analysis);
      return null;
    }

    final stable = _updateStability(analysis);
    if (!stable || !_stableLongEnough(analysis.timestamp)) {
      return null;
    }

    _captureInProgress = true;
    _lastCaptureAt = DateTime.now();

    onEvent(const AutoCaptureEvent.perfectShotDetected());
    await Future<void>.delayed(const Duration(milliseconds: 350));
    onEvent(const AutoCaptureEvent.capturing());

    try {
      await capture(controller);
      return const AutoCaptureEvent.capturing();
    } catch (_) {
      final event = const AutoCaptureEvent.captureFailed();
      onEvent(event);
      return event;
    } finally {
      _captureInProgress = false;
      _stableSince = null;
      _stabilityBuffer.clear();
    }
  }

  bool _canAttemptCapture(
    AiFrameAnalysis analysis,
    CameraController controller,
  ) {
    final now = DateTime.now();
    final lastCapture = _lastCaptureAt;
    final leftEyeOpen =
        analysis.face?.primaryFace?.leftEyeOpenProbability ?? 1.0;
    final rightEyeOpen =
        analysis.face?.primaryFace?.rightEyeOpenProbability ?? 1.0;

    return !_captureInProgress &&
        controller.value.isInitialized &&
        !controller.value.isTakingPicture &&
        (lastCapture == null || now.difference(lastCapture) >= _cooldown) &&
        analysis.score.score > 90 &&
        analysis.face?.primaryFace != null &&
        leftEyeOpen > 0.45 &&
        rightEyeOpen > 0.45 &&
        analysis.coach.subjectCentered &&
        !analysis.decision.hasMajorSuggestion;
  }

  bool _updateStability(AiFrameAnalysis analysis) {
    final signature = _poseSignature(analysis.pose);
    if (signature.length < 4) {
      _stableSince = null;
      _stabilityBuffer.clear();
      return false;
    }

    _stabilityBuffer.add(signature);
    if (_stabilityBuffer.length > _bufferLimit) {
      _stabilityBuffer.removeAt(0);
    }

    if (_stabilityBuffer.length < 2) {
      _stableSince = null;
      return false;
    }

    final stable =
        _averageMovement(_stabilityBuffer) <= _stableMovementThreshold;
    if (!stable) {
      _stableSince = null;
      return false;
    }

    _stableSince ??= analysis.timestamp;
    return true;
  }

  bool _stableLongEnough(DateTime now) {
    final stableSince = _stableSince;
    return stableSince != null &&
        now.difference(stableSince) >= _requiredStableDuration;
  }

  void _resetStabilityIfNeeded(AiFrameAnalysis analysis) {
    if (analysis.score.score <= 90 || analysis.decision.hasMajorSuggestion) {
      _stableSince = null;
      _stabilityBuffer.clear();
    }
  }

  Map<PoseLandmarkKind, Offset> _poseSignature(MediaPipePoseResult? pose) {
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
      final landmark = pose?.getLandmark(kind);
      if (landmark == null || landmark.visibility < 0.45) continue;
      points[kind] = Offset(landmark.x, landmark.y);
    }
    return points;
  }

  double _averageMovement(List<Map<PoseLandmarkKind, Offset>> buffer) {
    var movementSum = 0.0;
    var comparisons = 0;

    for (var index = 1; index < buffer.length; index += 1) {
      final previous = buffer[index - 1];
      final current = buffer[index];
      for (final entry in current.entries) {
        final previousPoint = previous[entry.key];
        if (previousPoint == null) continue;
        movementSum += (entry.value - previousPoint).distance;
        comparisons += 1;
      }
    }

    if (comparisons == 0) return double.infinity;
    return math.min(movementSum / comparisons, double.infinity);
  }
}
