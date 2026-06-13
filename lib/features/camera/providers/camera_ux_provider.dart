import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapyo/ai/camera_ux_controller.dart';
export 'package:snapyo/ai/camera_ux_controller.dart' show CameraUXState;

import 'ai_analysis_provider.dart';

final cameraUXControllerProvider =
    ChangeNotifierProvider.autoDispose<CameraUXController>((ref) {
  final controller = CameraUXController();

  ref.listen(aiAnalysisProvider, (previous, next) {
    final analysis = next.valueOrNull;
    if (analysis == null) return;
    controller.ingest(analysis);
  });

  ref.onDispose(controller.dispose);
  return controller;
});
