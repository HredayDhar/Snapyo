import 'dart:typed_data';

import 'package:snapyo/core/models/lighting_result.dart';

LightingResult computeHistogram(Uint8List yPlane) {
  const sampleStride = 16;
  var total = 0.0;
  var count = 0.0;
  var shadowCount = 0.0;
  var highlightCount = 0.0;

  for (var index = 0; index < yPlane.length; index += sampleStride) {
    final value = yPlane[index];
    total += value;
    count += 1;
    if (value < 60) {
      shadowCount += 1;
    }
    if (value > 200) {
      highlightCount += 1;
    }
  }

  final mean = count > 0 ? total / count : 0.0;
  final shadowRatio = count > 0 ? shadowCount / count : 0.0;
  final highlightRatio = count > 0 ? highlightCount / count : 0.0;
  final severity = _resolveSeverity(mean, shadowRatio, highlightRatio);

  return LightingResult(
    mean: mean,
    shadowRatio: shadowRatio,
    highlightRatio: highlightRatio,
    severity: severity,
  );
}

LightingSeverity _resolveSeverity(
  double mean,
  double shadowRatio,
  double highlightRatio,
) {
  if (shadowRatio > 0.35 || highlightRatio > 0.35 || mean < 80 || mean > 190) {
    return LightingSeverity.high;
  }
  if (shadowRatio > 0.15 || highlightRatio > 0.15 || mean < 120 || mean > 170) {
    return LightingSeverity.medium;
  }
  return LightingSeverity.low;
}
