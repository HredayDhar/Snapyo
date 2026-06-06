import 'suggestion.dart';

class DeviceTilt {
  final double pitch;
  final double roll;
  final Severity severity;

  const DeviceTilt({
    required this.pitch,
    required this.roll,
    required this.severity,
  });

  bool get isLevel => severity == Severity.low;

  @override
  String toString() =>
      'DeviceTilt(pitch: $pitch, roll: $roll, severity: $severity)';
}
