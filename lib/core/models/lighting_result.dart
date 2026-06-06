enum LightingSeverity { low, medium, high }

class LightingResult {
  final double mean;
  final double shadowRatio;
  final double highlightRatio;
  final LightingSeverity severity;

  const LightingResult({
    required this.mean,
    required this.shadowRatio,
    required this.highlightRatio,
    required this.severity,
  });

  factory LightingResult.empty() {
    return const LightingResult(
      mean: 0,
      shadowRatio: 0,
      highlightRatio: 0,
      severity: LightingSeverity.low,
    );
  }

  LightingResult copyWith({
    double? mean,
    double? shadowRatio,
    double? highlightRatio,
    LightingSeverity? severity,
  }) {
    return LightingResult(
      mean: mean ?? this.mean,
      shadowRatio: shadowRatio ?? this.shadowRatio,
      highlightRatio: highlightRatio ?? this.highlightRatio,
      severity: severity ?? this.severity,
    );
  }

  @override
  String toString() {
    return 'LightingResult(mean: ${mean.toStringAsFixed(1)}, shadowRatio: ${shadowRatio.toStringAsFixed(2)}, highlightRatio: ${highlightRatio.toStringAsFixed(2)}, severity: $severity)';
  }
}
