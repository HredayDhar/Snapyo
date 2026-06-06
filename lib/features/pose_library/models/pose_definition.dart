class PoseParseException implements Exception {
  final String message;
  PoseParseException(this.message);

  @override
  String toString() => 'PoseParseException: $message';
}

enum PoseGenre { wedding, fashion, sports, portrait }

class PoseDefinition {
  final String id;
  final String name;
  final String description;
  final List<String> tips;
  final String silhouette;
  final Map<String, List<int>> keyAngles;

  PoseDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.tips,
    required this.silhouette,
    required this.keyAngles,
  });

  factory PoseDefinition.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String ||
        json['name'] is! String ||
        json['description'] is! String) {
      throw PoseParseException('Missing required fields in pose definition');
    }
    final keyAngles = <String, List<int>>{};
    if (json['keyAngles'] is! Map<String, dynamic>) {
      throw PoseParseException('Invalid keyAngles format');
    }
    for (final entry in (json['keyAngles'] as Map<String, dynamic>).entries) {
      if (entry.value is! List) {
        throw PoseParseException('Invalid key angle values for ${entry.key}');
      }
      keyAngles[entry.key] = List<int>.from(
        entry.value.map((dynamic value) => value as int),
      );
    }
    final tips = <String>[];
    if (json['tips'] is List) {
      tips.addAll(
        (json['tips'] as List).map((dynamic item) => item.toString()),
      );
    }
    return PoseDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      tips: tips,
      silhouette: json['silhouette'] as String? ?? '',
      keyAngles: keyAngles,
    );
  }
}
