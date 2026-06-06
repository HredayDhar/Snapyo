import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

import '../models/device_tilt.dart';
import '../models/suggestion.dart';

class SensorService {
  const SensorService();

  Stream<DeviceTilt> tiltStream() {
    return accelerometerEventStream()
        .map((event) {
          final pitch = _radiansToDegrees(atan2(event.y, event.z));
          final roll = _radiansToDegrees(atan2(event.x, event.z));
          final severity = _resolveSeverity(pitch, roll);
          return DeviceTilt(pitch: pitch, roll: roll, severity: severity);
        })
        .handleError((_) {}, test: (error) => true);
  }

  static double _radiansToDegrees(double radians) {
    return radians * 180 / pi;
  }

  static Severity _resolveSeverity(double pitch, double roll) {
    final tiltMagnitude = max(pitch.abs(), roll.abs());
    if (tiltMagnitude > 15) {
      return Severity.high;
    }
    if (tiltMagnitude > 7) {
      return Severity.medium;
    }
    return Severity.low;
  }
}
