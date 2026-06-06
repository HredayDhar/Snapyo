import 'dart:async';

import 'package:camera/camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/core/models/lighting_result.dart';
import 'package:snapyo/features/camera/providers/camera_frame_provider.dart';
import 'package:snapyo/features/lighting/services/lighting_analyser.dart';

part 'lighting_provider.g.dart';

@riverpod
class LightingNotifier extends _$LightingNotifier {
  bool _isBusy = false;
  int _frameCount = 0;

  @override
  Stream<LightingResult> build() async* {
    final streamAsync = ref.watch(cameraFrameProvider);
    if (!streamAsync.hasValue) {
      return;
    }

    final stream = streamAsync.asData?.value as Stream<CameraImage>?;
    if (stream == null) return;

    await for (final image in stream) {
      _frameCount += 1;
      if (_isBusy || _frameCount % 10 != 0) {
        continue;
      }
      _isBusy = true;
      try {
        yield await LightingAnalyser.analyse(image);
      } catch (_) {
        continue;
      } finally {
        _isBusy = false;
      }
    }
  }
}
