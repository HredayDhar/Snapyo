import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

enum SceneType { indoor, outdoor, beach, mountain, street, forest }

class SceneClassification {
  final SceneType scene;
  final double confidence;
  final List<SceneLabelScore> labels;
  final bool modelAvailable;

  const SceneClassification({
    required this.scene,
    required this.confidence,
    required this.labels,
    required this.modelAvailable,
  });

  factory SceneClassification.empty() {
    return const SceneClassification(
      scene: SceneType.outdoor,
      confidence: 0,
      labels: [],
      modelAvailable: false,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'scene': scene.name,
      'confidence': confidence,
      'modelAvailable': modelAvailable,
      'labels': labels.map((label) => label.toJson()).toList(),
    };
  }
}

class SceneLabelScore {
  final String label;
  final double score;

  const SceneLabelScore({required this.label, required this.score});

  Map<String, Object?> toJson() {
    return {'label': label, 'score': score};
  }
}

class SceneService {
  final String modelAsset;
  final String labelsAsset;
  final double floatInputMean;
  final double floatInputStd;
  final int numThreads;

  Interpreter? _interpreter;
  List<String> _labels = const [];
  bool _loadAttempted = false;
  bool _modelAvailable = false;

  SceneService({
    this.modelAsset = 'assets/ai/scene_classifier.tflite',
    this.labelsAsset = 'assets/ai/scene_labels.txt',
    this.floatInputMean = 127.5,
    this.floatInputStd = 127.5,
    this.numThreads = 2,
  });

  Future<SceneClassification> classify(CameraImage image) async {
    await _ensureLoaded();
    final interpreter = _interpreter;
    if (interpreter == null || !_modelAvailable) {
      return SceneClassification.empty();
    }

    final inputTensor = interpreter.getInputTensor(0);
    final outputTensor = interpreter.getOutputTensor(0);
    final inputShape = inputTensor.shape;
    if (inputShape.length != 4) {
      return SceneClassification.empty();
    }

    final inputHeight = inputShape[1];
    final inputWidth = inputShape[2];
    final input = _buildInput(
      image: image,
      width: inputWidth,
      height: inputHeight,
      tensorType: inputTensor.type,
    );

    final outputSize = outputTensor.numElements();
    final output = outputTensor.type == TensorType.float32
        ? List<double>.filled(outputSize, 0).reshape<double>(outputTensor.shape)
        : List<int>.filled(outputSize, 0).reshape<int>(outputTensor.shape);

    interpreter.run(input, output);

    final scores = _flattenOutput(output, outputTensor.type, outputTensor);
    final rankedLabels = _rankLabels(scores);
    final scene = _resolveScene(rankedLabels);

    return SceneClassification(
      scene: scene.scene,
      confidence: scene.score.clamp(0.0, 1.0),
      labels: rankedLabels.take(5).toList(growable: false),
      modelAvailable: true,
    );
  }

  Future<void> _ensureLoaded() async {
    if (_loadAttempted) return;
    _loadAttempted = true;

    try {
      final options = InterpreterOptions()..threads = numThreads;
      _interpreter = await Interpreter.fromAsset(modelAsset, options: options);
      final labelsText = await rootBundle.loadString(labelsAsset);
      _labels = labelsText
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
      _modelAvailable = true;
    } on Object {
      _modelAvailable = false;
    }
  }

  Object _buildInput({
    required CameraImage image,
    required int width,
    required int height,
    required TensorType tensorType,
  }) {
    final length = width * height * 3;
    final values = tensorType == TensorType.float32
        ? List<double>.filled(length, 0)
        : List<int>.filled(length, 0);

    var index = 0;
    for (var y = 0; y < height; y += 1) {
      final sourceY = ((y + 0.5) * image.height / height).floor().clamp(
        0,
        image.height - 1,
      );
      for (var x = 0; x < width; x += 1) {
        final sourceX = ((x + 0.5) * image.width / width).floor().clamp(
          0,
          image.width - 1,
        );
        final rgb = _readRgb(image, sourceX, sourceY);
        if (tensorType == TensorType.float32) {
          values[index++] = (rgb.red - floatInputMean) / floatInputStd;
          values[index++] = (rgb.green - floatInputMean) / floatInputStd;
          values[index++] = (rgb.blue - floatInputMean) / floatInputStd;
        } else {
          values[index++] = rgb.red;
          values[index++] = rgb.green;
          values[index++] = rgb.blue;
        }
      }
    }

    return values.reshape([1, height, width, 3]);
  }

  List<double> _flattenOutput(
    Object output,
    TensorType tensorType,
    Tensor outputTensor,
  ) {
    final flattened = (output as List).flatten<dynamic>();
    if (tensorType == TensorType.float32) {
      return flattened.cast<double>();
    }

    final scale = outputTensor.params.scale == 0
        ? 1.0
        : outputTensor.params.scale;
    final zeroPoint = outputTensor.params.zeroPoint;
    return flattened
        .cast<int>()
        .map((value) => (value - zeroPoint) * scale)
        .toList(growable: false);
  }

  List<SceneLabelScore> _rankLabels(List<double> scores) {
    final ranked = <SceneLabelScore>[];
    for (var index = 0; index < scores.length; index += 1) {
      final label = index < _labels.length ? _labels[index] : 'class_$index';
      ranked.add(SceneLabelScore(label: label, score: scores[index]));
    }
    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked;
  }

  _ResolvedScene _resolveScene(List<SceneLabelScore> labels) {
    final sceneScores = <SceneType, double>{
      for (final scene in SceneType.values) scene: 0,
    };

    for (final labelScore in labels.take(8)) {
      final scene = _sceneForLabel(labelScore.label);
      if (scene == null) continue;
      sceneScores[scene] = sceneScores[scene]! + max(0, labelScore.score);
    }

    final best = sceneScores.entries.reduce(
      (a, b) => a.value >= b.value ? a : b,
    );
    if (best.value > 0) {
      return _ResolvedScene(scene: best.key, score: best.value);
    }

    return _ResolvedScene(
      scene: SceneType.outdoor,
      score: labels.isEmpty ? 0 : min(labels.first.score, 0.3),
    );
  }

  SceneType? _sceneForLabel(String label) {
    final normalized = label.toLowerCase().replaceAll('_', ' ');
    if (_containsAny(normalized, const [
      'beach',
      'seashore',
      'coast',
      'ocean',
      'sea',
      'sandbar',
    ])) {
      return SceneType.beach;
    }
    if (_containsAny(normalized, const [
      'mountain',
      'alp',
      'volcano',
      'valley',
      'cliff',
      'peak',
      'canyon',
    ])) {
      return SceneType.mountain;
    }
    if (_containsAny(normalized, const [
      'street',
      'road',
      'highway',
      'alley',
      'sidewalk',
      'crosswalk',
      'downtown',
      'traffic',
    ])) {
      return SceneType.street;
    }
    if (_containsAny(normalized, const [
      'forest',
      'woods',
      'jungle',
      'rainforest',
      'grove',
      'tree farm',
    ])) {
      return SceneType.forest;
    }
    if (_containsAny(normalized, const [
      'indoor',
      'room',
      'kitchen',
      'bedroom',
      'office',
      'lobby',
      'restaurant',
      'corridor',
      'classroom',
      'shop',
      'store',
    ])) {
      return SceneType.indoor;
    }
    if (_containsAny(normalized, const [
      'outdoor',
      'field',
      'park',
      'garden',
      'sky',
      'landscape',
      'yard',
    ])) {
      return SceneType.outdoor;
    }
    return null;
  }

  bool _containsAny(String value, List<String> tokens) {
    return tokens.any(value.contains);
  }

  _Rgb _readRgb(CameraImage image, int x, int y) {
    if (image.planes.isEmpty) return const _Rgb(0, 0, 0);
    if (image.format.group == ImageFormatGroup.bgra8888) {
      return _readBgra(image, x, y);
    }
    if (image.planes.length == 1) {
      return _readNv21(image, x, y);
    }
    return _readYuv420(image, x, y);
  }

  _Rgb _readBgra(CameraImage image, int x, int y) {
    final plane = image.planes.first;
    final offset = y * plane.bytesPerRow + x * 4;
    if (offset + 2 >= plane.bytes.length) return const _Rgb(0, 0, 0);
    return _Rgb(
      plane.bytes[offset + 2],
      plane.bytes[offset + 1],
      plane.bytes[offset],
    );
  }

  _Rgb _readNv21(CameraImage image, int x, int y) {
    final bytes = image.planes.first.bytes;
    final frameSize = image.width * image.height;
    final yIndex = y * image.width + x;
    final uvIndex = frameSize + (y >> 1) * image.width + (x & ~1);
    if (yIndex >= bytes.length || uvIndex + 1 >= bytes.length) {
      return const _Rgb(0, 0, 0);
    }
    return _yuvToRgb(bytes[yIndex], bytes[uvIndex + 1], bytes[uvIndex]);
  }

  _Rgb _readYuv420(CameraImage image, int x, int y) {
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final yValue = yPlane.bytes[y * yPlane.bytesPerRow + x];
    final uvX = x >> 1;
    final uvY = y >> 1;
    final uIndex = uvY * uPlane.bytesPerRow + uvX * (uPlane.bytesPerPixel ?? 1);
    final vIndex = uvY * vPlane.bytesPerRow + uvX * (vPlane.bytesPerPixel ?? 1);
    if (uIndex >= uPlane.bytes.length || vIndex >= vPlane.bytes.length) {
      return const _Rgb(0, 0, 0);
    }
    return _yuvToRgb(yValue, uPlane.bytes[uIndex], vPlane.bytes[vIndex]);
  }

  _Rgb _yuvToRgb(int y, int u, int v) {
    final yDouble = y.toDouble();
    final uDouble = u - 128.0;
    final vDouble = v - 128.0;
    final red = (yDouble + 1.370705 * vDouble).round().clamp(0, 255);
    final green = (yDouble - 0.337633 * uDouble - 0.698001 * vDouble)
        .round()
        .clamp(0, 255);
    final blue = (yDouble + 1.732446 * uDouble).round().clamp(0, 255);
    return _Rgb(red, green, blue);
  }

  Future<void> close() async {
    _interpreter?.close();
    _interpreter = null;
  }
}

class _Rgb {
  final int red;
  final int green;
  final int blue;

  const _Rgb(this.red, this.green, this.blue);
}

class _ResolvedScene {
  final SceneType scene;
  final double score;

  const _ResolvedScene({required this.scene, required this.score});
}
