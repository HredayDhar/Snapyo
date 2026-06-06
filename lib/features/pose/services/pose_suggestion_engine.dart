import 'package:snapyo/core/models/pose_match.dart';
import 'package:snapyo/core/models/suggestion.dart';

class PoseSuggestionEngine {
  const PoseSuggestionEngine._();

  static Suggestion fromPoseMatch(PoseMatch match) {
    final title = 'Improve your pose';
    final message = match.worstJoint != null
        ? 'Adjust ${match.worstJoint} by ${match.deviation?.toStringAsFixed(0)}° for a stronger match.'
        : 'Keep your key joints visible and try again.';

    return Suggestion(
      type: SuggestionType.pose,
      severity: Severity.medium,
      title: title,
      message: message,
    );
  }
}
