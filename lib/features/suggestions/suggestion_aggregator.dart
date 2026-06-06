import 'package:snapyo/core/models/composition_result.dart';
import 'package:snapyo/core/models/device_tilt.dart';
import 'package:snapyo/core/models/lighting_result.dart';
import 'package:snapyo/core/models/pose_match.dart';
import 'package:snapyo/core/models/suggestion.dart';

class SuggestionAggregator {
  const SuggestionAggregator._();

  static List<Suggestion> aggregate({
    required DeviceTilt tilt,
    required LightingResult lighting,
    required CompositionResult composition,
    required PoseMatch? poseMatch,
  }) {
    final suggestions = <Suggestion>[];

    if (tilt.severity != Severity.low) {
      suggestions.add(_tiltSuggestion(tilt));
    }
    if (lighting.severity != LightingSeverity.low) {
      suggestions.add(_lightingSuggestion(lighting));
    }
    if (poseMatch != null) {
      suggestions.add(_poseSuggestion(poseMatch));
    }
    if (!composition.isOnThird || !composition.isOnGoldenRatio) {
      suggestions.add(_compositionSuggestion(composition));
    }

    suggestions.sort(_compareByPriority);
    return suggestions;
  }

  static Suggestion _tiltSuggestion(DeviceTilt tilt) {
    return Suggestion(
      type: SuggestionType.tilt,
      severity: Severity.high,
      title: 'Stabilize the device',
      message:
          'Your phone is tilted ${tilt.roll.abs().toStringAsFixed(1)}° horizontally and ${tilt.pitch.abs().toStringAsFixed(1)}° vertically.',
    );
  }

  static Suggestion _lightingSuggestion(LightingResult lighting) {
    final severity = lighting.severity == LightingSeverity.high
        ? Severity.high
        : Severity.medium;
    final message = lighting.mean < 100
        ? 'Scene is dark. Add more light or move closer to the subject.'
        : 'Highlights or shadows are extreme. Try a softer angle.';
    return Suggestion(
      type: SuggestionType.lighting,
      severity: severity,
      title: 'Improve lighting',
      message: message,
    );
  }

  static Suggestion _poseSuggestion(PoseMatch poseMatch) {
    final message = poseMatch.worstJoint != null
        ? 'Adjust ${poseMatch.worstJoint} by ${poseMatch.deviation?.toStringAsFixed(0)}°.'
        : 'Hold the pose steady and keep key joints visible.';
    return Suggestion(
      type: SuggestionType.pose,
      severity: Severity.medium,
      title: 'Refine pose',
      message: message,
    );
  }

  static Suggestion _compositionSuggestion(CompositionResult composition) {
    final title = composition.isOnThird ? 'Golden ratio' : 'Rule of thirds';
    return Suggestion(
      type: SuggestionType.composition,
      severity: Severity.low,
      title: title,
      message:
          'Adjust framing to keep the subject closer to a strong composition point.',
    );
  }

  static int _compareByPriority(Suggestion a, Suggestion b) {
    const order = {
      SuggestionType.tilt: 0,
      SuggestionType.lighting: 1,
      SuggestionType.pose: 2,
      SuggestionType.composition: 3,
    };
    return order[a.type]!.compareTo(order[b.type]!);
  }
}
