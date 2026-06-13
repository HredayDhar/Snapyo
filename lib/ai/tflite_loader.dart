import 'dart:math' as math;

import 'package:tflite_flutter/tflite_flutter.dart';

class TfliteLoader {
  const TfliteLoader._();

  static Future<Interpreter?> loadAsset({
    required String assetPath,
    int threads = 2,
  }) async {
    try {
      final options = InterpreterOptions()..threads = threads;
      return Interpreter.fromAsset(assetPath, options: options);
    } catch (_) {
      return null;
    }
  }

  static List<double> softmax(List<double> logits) {
    if (logits.isEmpty) return const [];
    final maxLogit = logits.reduce((a, b) => a > b ? a : b);
    final exps = logits
        .map((value) => math.exp(value - maxLogit))
        .toList(growable: false);
    final sum = exps.fold<double>(0, (acc, value) => acc + value);
    if (sum <= 0) return List<double>.filled(logits.length, 0);
    return exps.map((value) => value / sum).toList(growable: false);
  }
}
