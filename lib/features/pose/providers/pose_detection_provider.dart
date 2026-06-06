import 'dart:async';

import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../camera/providers/camera_frame_provider.dart';
import '../../camera/providers/camera_provider.dart';
import '../services/pose_detector_service.dart';

part 'pose_detection_provider.g.dart';

@riverpod
class PoseDetectionNotifier extends _$PoseDetectionNotifier {
  final _service = PoseDetectorService();
  bool _isBusy = false;
  int _frameCount = 0;

  @override
  Stream<Pose?> build() {
    ref.onDispose(_service.close);
    final cameraAsync = ref.watch(cameraProviderProvider);
    if (!cameraAsync.hasValue) {
      return const Stream.empty();
    }
    return _poseStream(cameraAsync.value!);
  }

  Stream<Pose?> _poseStream(CameraController controller) async* {
    final streamAsync = ref.watch(cameraFrameProvider);
    if (!streamAsync.hasValue) {
      return;
    }

    final stream = streamAsync.asData?.value as Stream<CameraImage>?;
    if (stream == null) return;

    await for (final image in stream) {
      _frameCount += 1;
      if (_isBusy || _frameCount % 3 != 0) {
        continue;
      }
      _isBusy = true;
      try {
        final pose = await _service.detectPose(image, controller.description);
        if (pose != null) {
          yield pose;
        }
      } catch (_) {
        continue;
      } finally {
        _isBusy = false;
      }
    }
  }
}
