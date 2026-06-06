enum SuggestionType { tilt, lighting, pose, composition }

enum Severity { low, medium, high }

class Suggestion {
  final SuggestionType type;
  final Severity severity;
  final String title;
  final String message;

  const Suggestion({
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
  });
}
