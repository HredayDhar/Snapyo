import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:snapyo/core/models/lighting_result.dart';
import 'package:snapyo/core/services/isolate_runner.dart';
import 'package:snapyo/features/lighting/services/histogram_computer.dart';

class LightingAnalyser {
  const LightingAnalyser._();

  static Future<LightingResult> analyse(CameraImage image) async {
    if (image.planes.isEmpty) {
      return LightingResult.empty();
    }

    final yPlane = image.planes.first.bytes;
    return await IsolateRunner.run<Uint8List, LightingResult>(
      computeHistogram,
      yPlane,
    );
  }
}
