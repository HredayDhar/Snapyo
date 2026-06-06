import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/core/models/composition_result.dart';
import 'package:snapyo/core/models/device_tilt.dart';
import 'package:snapyo/core/models/lighting_result.dart';
import 'package:snapyo/core/models/suggestion.dart';
import 'package:snapyo/features/composition/providers/composition_provider.dart';
import 'package:snapyo/features/lighting/providers/lighting_provider.dart';
import 'package:snapyo/features/pose/providers/pose_detection_provider.dart';
import 'package:snapyo/features/suggestions/suggestion_aggregator.dart';
import 'package:snapyo/features/suggestions/providers/device_tilt_provider.dart';

part 'suggestion_provider.g.dart';

@riverpod
class SuggestionNotifier extends _$SuggestionNotifier {
  final Map<SuggestionType, DateTime> _lastShown = {};

  @override
  List<Suggestion> build() {
    ref.listen<AsyncValue<DeviceTilt>>(
      deviceTiltProvider,
      (_, __) => state = _computeSuggestions(),
    );
    ref.listen<AsyncValue<LightingResult>>(
      lightingNotifierProvider,
      (_, __) => state = _computeSuggestions(),
    );
    ref.listen<CompositionResult>(
      compositionProvider,
      (_, __) => state = _computeSuggestions(),
    );
    ref.listen<AsyncValue<Pose?>>(
      poseDetectionNotifierProvider,
      (_, __) => state = _computeSuggestions(),
    );
    return _computeSuggestions();
  }

  List<Suggestion> _computeSuggestions() {
    final tilt =
        ref.watch(deviceTiltProvider).valueOrNull ??
        const DeviceTilt(pitch: 0, roll: 0, severity: Severity.low);
    final lighting =
        ref.watch(lightingNotifierProvider).valueOrNull ??
        LightingResult.empty();
    final composition = ref.watch(compositionProvider);
    final pose = ref.watch(poseDetectionNotifierProvider).valueOrNull;

    final suggestions = SuggestionAggregator.aggregate(
      tilt: tilt,
      lighting: lighting,
      composition: composition,
      poseMatch: pose == null ? null : null,
    );

    final filtered = suggestions.where(_cooldownFilter).toList();
    if (filtered.isNotEmpty) {
      for (final suggestion in filtered) {
        _lastShown[suggestion.type] = DateTime.now();
      }
    }

    return filtered.take(2).toList();
  }

  bool _cooldownFilter(Suggestion suggestion) {
    final last = _lastShown[suggestion.type];
    if (last == null) {
      return true;
    }
    return DateTime.now().difference(last) > const Duration(seconds: 4);
  }
}
