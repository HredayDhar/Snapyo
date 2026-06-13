import 'package:flutter/services.dart';

import 'package:snapyo/ai/pose_converter.dart';
import 'package:snapyo/ai/tflite_loader.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

enum PoseClassLabel {
  goodPose,
  badPose,
  selfiePose,
  fashionPose,
  professionalPose,
  gymPose,
}

extension PoseClassLabelJson on PoseClassLabel {
  String get wireName {
    switch (this) {
      case PoseClassLabel.goodPose:
        return 'good_pose';
      case PoseClassLabel.badPose:
        return 'bad_pose';
      case PoseClassLabel.selfiePose:
        return 'selfie_pose';
      case PoseClassLabel.fashionPose:
        return 'fashion_pose';
      case PoseClassLabel.professionalPose:
        return 'professional_pose';
      case PoseClassLabel.gymPose:
        return 'gym_pose';
    }
  }
}

class PoseClassificationResult {
  final PoseClassLabel label;
  final double confidence;
  final Map<PoseClassLabel, double> scores;
  final bool modelAvailable;

  const PoseClassificationResult({
    required this.label,
    required this.confidence,
    required this.scores,
    required this.modelAvailable,
  });

  factory PoseClassificationResult.empty() {
    return const PoseClassificationResult(
      label: PoseClassLabel.goodPose,
      confidence: 0,
      scores: {},
      modelAvailable: false,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'label': label.wireName,
      'confidence': confidence,
      'scores': scores.map((key, value) => MapEntry(key.wireName, value)),
      'modelAvailable': modelAvailable,
    };
  }
}

class PoseClassifierContext {
  final double faceSizeRatio;
  final double centerOffset;
  final double shoulderTilt;
  final double lightingQuality;

  const PoseClassifierContext({
    required this.faceSizeRatio,
    required this.centerOffset,
    required this.shoulderTilt,
    required this.lightingQuality,
  });

  factory PoseClassifierContext.empty() {
    return const PoseClassifierContext(
      faceSizeRatio: 0,
      centerOffset: 0,
      shoulderTilt: 0,
      lightingQuality: 0,
    );
  }
}

class MoveNetClassifier {
  final String modelAsset;
  final String labelsAsset;
  final int threads;

  Interpreter? _interpreter;
  List<String> _labels = const [];
  bool _initialized = false;
  bool _modelAvailable = false;

  MoveNetClassifier({
    this.modelAsset = 'assets/ai/movenet_pose_classifier.tflite',
    this.labelsAsset = 'assets/ai/movenet_pose_labels.txt',
    this.threads = 2,
  });

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _interpreter = await TfliteLoader.loadAsset(
      assetPath: modelAsset,
      threads: threads,
    );
    if (_interpreter == null) {
      _modelAvailable = false;
      return;
    }

    try {
      final labels = await _loadLabels();
      _labels = labels.isEmpty
          ? PoseClassLabel.values.map((value) => value.name).toList()
          : labels;
      _modelAvailable = true;
    } catch (_) {
      _modelAvailable = false;
    }
  }

  Future<PoseClassificationResult> classify({
    required List<NormalizedKeypoint> keypoints,
    required PoseClassifierContext context,
  }) async {
    await initialize();
    final interpreter = _interpreter;
    if (interpreter == null || !_modelAvailable) {
      return _heuristicClassification(keypoints, context);
    }

    try {
      final inputTensor = interpreter.getInputTensor(0);
      final outputTensor = interpreter.getOutputTensor(0);
      final input = _buildInput(inputTensor, keypoints);
      final output = _buildOutput(outputTensor);
      interpreter.run(input, output);

      final probabilities = _readProbabilities(outputTensor, output);
      final ranked = _scoreMap(probabilities);
      return _resultFromScores(ranked);
    } catch (_) {
      return _heuristicClassification(keypoints, context);
    }
  }

  Future<List<String>> _loadLabels() async {
    // Try loading an external label file when present. Missing assets fall back.
    try {
      final raw = await rootBundle.loadString(labelsAsset);
      return raw
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Object _buildInput(Tensor inputTensor, List<NormalizedKeypoint> keypoints) {
    final shape = inputTensor.shape;
    final totalElements = inputTensor.numElements();
    final values = <double>[];

    for (final keypoint in keypoints) {
      values.add(keypoint.x);
      values.add(keypoint.y);
      values.add(keypoint.z);
      values.add(keypoint.visibility);
    }

    while (values.length < totalElements) {
      values.add(0);
    }
    if (values.length > totalElements) {
      values.removeRange(totalElements, values.length);
    }

    if (shape.length == 2) {
      return values.reshape(shape);
    }
    if (shape.length == 3 || shape.length == 4) {
      return values.reshape(shape);
    }
    return values.reshape([1, values.length]);
  }

  Object _buildOutput(Tensor outputTensor) {
    final shape = outputTensor.shape;
    final size = outputTensor.numElements();
    if (outputTensor.type == TensorType.float32) {
      return List<double>.filled(size, 0).reshape(shape);
    }
    return List<int>.filled(size, 0).reshape(shape);
  }

  List<double> _readProbabilities(Tensor outputTensor, Object output) {
    final flattened = (output as List).flatten<dynamic>();
    if (outputTensor.type == TensorType.float32) {
      final values = flattened.cast<double>().toList(growable: false);
      return values.length > 1 ? TfliteLoader.softmax(values) : values;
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

  Map<PoseClassLabel, double> _scoreMap(List<double> probabilities) {
    final scores = <PoseClassLabel, double>{};
    final labelOrder = _labels
        .map(_labelFromString)
        .whereType<PoseClassLabel>()
        .toList();
    final labels = labelOrder.length == PoseClassLabel.values.length
        ? labelOrder
        : PoseClassLabel.values;

    for (var index = 0; index < labels.length; index += 1) {
      final label = labels[index];
      final score = index < probabilities.length ? probabilities[index] : 0.0;
      scores[label] = score;
    }
    return scores;
  }

  PoseClassLabel? _labelFromString(String value) {
    switch (value.trim()) {
      case 'good_pose':
      case 'goodPose':
        return PoseClassLabel.goodPose;
      case 'bad_pose':
      case 'badPose':
        return PoseClassLabel.badPose;
      case 'selfie_pose':
      case 'selfiePose':
        return PoseClassLabel.selfiePose;
      case 'fashion_pose':
      case 'fashionPose':
        return PoseClassLabel.fashionPose;
      case 'professional_pose':
      case 'professionalPose':
        return PoseClassLabel.professionalPose;
      case 'gym_pose':
      case 'gymPose':
        return PoseClassLabel.gymPose;
    }
    return null;
  }

  PoseClassificationResult _resultFromScores(
    Map<PoseClassLabel, double> scores,
  ) {
    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return PoseClassificationResult(
      label: best.key,
      confidence: best.value.clamp(0.0, 1.0),
      scores: scores,
      modelAvailable: true,
    );
  }

  PoseClassificationResult _heuristicClassification(
    List<NormalizedKeypoint> keypoints,
    PoseClassifierContext context,
  ) {
    final shoulderLeft = keypoints[5];
    final shoulderRight = keypoints[6];
    final hipLeft = keypoints[11];
    final hipRight = keypoints[12];
    final ankleLeft = keypoints[15];
    final ankleRight = keypoints[16];
    final shoulderTilt = (shoulderLeft.y - shoulderRight.y).abs();
    final torsoCenter =
        ((shoulderLeft.x + shoulderRight.x) / 2) -
        ((hipLeft.x + hipRight.x) / 2);
    final stanceWidth = (ankleLeft.x - ankleRight.x).abs();
    final faceLarge = context.faceSizeRatio > 0.20;
    final closeToCenter = context.centerOffset < 0.18;
    final upright = shoulderTilt < 0.05 && torsoCenter.abs() < 0.08;
    final energetic = stanceWidth > 0.35;

    final scores = <PoseClassLabel, double>{
      PoseClassLabel.goodPose: upright ? 0.82 : 0.22,
      PoseClassLabel.badPose: upright ? 0.18 : 0.85,
      PoseClassLabel.selfiePose: faceLarge && closeToCenter ? 0.88 : 0.20,
      PoseClassLabel.fashionPose: closeToCenter && stanceWidth > 0.22
          ? 0.74
          : 0.18,
      PoseClassLabel.professionalPose: upright && context.lightingQuality > 0.55
          ? 0.86
          : 0.28,
      PoseClassLabel.gymPose: energetic ? 0.84 : 0.24,
    };

    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return PoseClassificationResult(
      label: best.key,
      confidence: best.value.clamp(0.0, 1.0),
      scores: scores,
      modelAvailable: false,
    );
  }

  Future<void> close() async {
    _interpreter?.close();
    _interpreter = null;
    _modelAvailable = false;
    _initialized = false;
  }
}
