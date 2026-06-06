import 'dart:ui';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/core/models/composition_result.dart';
import 'package:snapyo/features/composition/services/composition_analyser.dart';
import 'package:snapyo/features/pose/providers/pose_detection_provider.dart';

part 'composition_provider.g.dart';

@riverpod
CompositionResult composition(CompositionRef ref) {
  final poseAsync = ref.watch(poseDetectionNotifierProvider);
  final pose = poseAsync.valueOrNull;

  if (pose == null) {
    return CompositionResult.empty();
  }

  return CompositionAnalyser.analyse(pose, const Size(1080, 1920));
}
