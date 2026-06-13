import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapyo/ai/ai_controller.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

import 'camera_provider.dart';
import 'camera_settings_provider.dart';

final aiAnalysisProvider = StreamProvider.autoDispose<AiFrameAnalysis>((ref) {
  final cameraAsync = ref.watch(cameraProviderProvider);
  if (!cameraAsync.hasValue) {
    return const Stream.empty();
  }

  final controller = cameraAsync.requireValue;
  final mode = ref.watch(coachModeProvider);
  final aiController = AIController();
  final output = StreamController<AiFrameAnalysis>.broadcast();
  var disposed = false;

  ref.onDispose(() async {
    disposed = true;
    await aiController.dispose();
    await output.close();
  });

  final subscription = ref
      .read(cameraProviderProvider.notifier)
      .cameraStream
      .listen((CameraImage image) async {
        if (disposed || output.isClosed) return;
        final analysis = await aiController.processFrame(
          image: image,
          camera: controller.description,
          mode: mode,
        );
        if (analysis != null && !disposed && !output.isClosed) {
          output.add(analysis);
        }
      });

  ref.onDispose(subscription.cancel);
  return output.stream;
});
