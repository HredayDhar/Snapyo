import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:snapyo/ai/suggestion_engine.dart';
import 'package:snapyo/ai/pose_decision_engine.dart';

enum FrameQualityMetric { pose, composition, face, stability }

class FrameQualitySample {
  final int poseScore;
  final int compositionScore;
  final int faceScore;
  final int stabilityScore;
  final DateTime timestamp;

  const FrameQualitySample({
    required this.poseScore,
    required this.compositionScore,
    required this.faceScore,
    required this.stabilityScore,
    required this.timestamp,
  });

  double weightedScore() {
    return poseScore * 0.4 +
        compositionScore * 0.3 +
        faceScore * 0.2 +
        stabilityScore * 0.1;
  }
}

class FrameQualityBuffer {
  final int maxFrames;
  final ListQueue<FrameQualitySample> _frames = ListQueue<FrameQualitySample>();
  FrameQualitySample? _bestSample;

  FrameQualityBuffer({this.maxFrames = 20});

  FrameQualitySample? get bestSample => _bestSample;
  List<FrameQualitySample> get frames => List.unmodifiable(_frames);

  FrameQualitySample? add(FrameQualitySample sample) {
    _frames.addLast(sample);
    while (_frames.length > maxFrames) {
      _frames.removeFirst();
    }

    final currentBest = _bestSample;
    if (currentBest == null ||
        sample.weightedScore() >= currentBest.weightedScore()) {
      _bestSample = sample;
    } else if (!_frames.contains(currentBest)) {
      _bestSample = _frames.reduce(
        (a, b) => a.weightedScore() >= b.weightedScore() ? a : b,
      );
    }

    return _bestSample;
  }

  bool get bestShotFound {
    final best = _bestSample;
    if (best == null || _frames.isEmpty) return false;
    final latest = _frames.last;
    return identical(best, latest) && best.weightedScore() >= 90;
  }
}

class SuggestionBundle {
  final String? primary;
  final List<String> secondary;
  final String issueKey;
  final bool faceIssueActive;
  final bool majorIssueActive;

  const SuggestionBundle({
    required this.primary,
    required this.secondary,
    required this.issueKey,
    required this.faceIssueActive,
    required this.majorIssueActive,
  });

  List<String> get visibleSuggestions {
    final values = <String>[
      if (primary != null) primary!,
      ...secondary,
    ];
    return values.take(3).toList(growable: false);
  }
}

class SuggestionPriorityEngine {
  const SuggestionPriorityEngine._();

  static SuggestionBundle prioritize(PoseDecisionResult decision) {
    if (decision.issues.isEmpty) {
      return const SuggestionBundle(
        primary: null,
        secondary: [],
        issueKey: '',
        faceIssueActive: false,
        majorIssueActive: false,
      );
    }

    final faceIssues = decision.issues
        .where((issue) => issue.type == PoseIssueType.faceDirection)
        .toList(growable: false);
    if (faceIssues.isNotEmpty) {
      return _bundleFromIssues(
        faceIssues,
        issueKeyPrefix: 'face',
        majorIssueActive: true,
        faceIssueActive: true,
      );
    }

    final postureIssues = decision.issues
        .where(
          (issue) =>
              issue.type == PoseIssueType.shoulders ||
              issue.type == PoseIssueType.headTilt ||
              issue.type == PoseIssueType.hips ||
              issue.type == PoseIssueType.bodyRotation ||
              issue.type == PoseIssueType.hands,
        )
        .toList(growable: false);
    if (postureIssues.isNotEmpty) {
      return _bundleFromIssues(
        postureIssues,
        issueKeyPrefix: 'posture',
        majorIssueActive: true,
        faceIssueActive: false,
      );
    }

    final framingIssues = decision.issues
        .where(
          (issue) =>
              issue.type == PoseIssueType.centering ||
              issue.type == PoseIssueType.distance ||
              issue.type == PoseIssueType.headroom,
        )
        .toList(growable: false);
    if (framingIssues.isNotEmpty) {
      return _bundleFromIssues(
        framingIssues,
        issueKeyPrefix: 'framing',
        majorIssueActive: true,
        faceIssueActive: false,
      );
    }

    final minor = decision.issues.first;
    return SuggestionBundle(
      primary: minor.suggestion,
      secondary: const [],
      issueKey: 'minor:${minor.type.name}',
      faceIssueActive: false,
      majorIssueActive: false,
    );
  }

  static SuggestionBundle _bundleFromIssues(
    List<PoseDecisionIssue> issues, {
    required String issueKeyPrefix,
    required bool majorIssueActive,
    required bool faceIssueActive,
  }) {
    final ranked = [...issues]
      ..sort((a, b) => b.priority.compareTo(a.priority));
    final primary = ranked.first;
    final secondary = ranked.skip(1).take(2).map((value) => value.suggestion).toList(
      growable: false,
    );
    return SuggestionBundle(
      primary: primary.suggestion,
      secondary: secondary,
      issueKey: '$issueKeyPrefix:${primary.type.name}:${primary.suggestion}',
      faceIssueActive: faceIssueActive,
      majorIssueActive: majorIssueActive,
    );
  }
}

class SmoothedCameraOutput {
  final double smoothedScore;
  final double scoreDelta;
  final SuggestionBundle suggestionBundle;
  final FrameQualitySample qualitySample;

  const SmoothedCameraOutput({
    required this.smoothedScore,
    required this.scoreDelta,
    required this.suggestionBundle,
    required this.qualitySample,
  });

  int get displayScore => smoothedScore.round().clamp(0, 100);
}

class SmoothingEngine {
  final int maxFrames;
  final ListQueue<double> _scoreHistory = ListQueue<double>();
  final ListQueue<String> _issueHistory = ListQueue<String>();
  SuggestionBundle? _stableSuggestion;

  SmoothingEngine({this.maxFrames = 10});

  SmoothedCameraOutput smooth({
    required AiFrameAnalysis analysis,
    required SuggestionBundle suggestionBundle,
  }) {
    final sample = FrameQualitySample(
      poseScore: _poseScore(analysis),
      compositionScore: analysis.composition.score,
      faceScore: _faceScore(analysis),
      stabilityScore: analysis.coach.poseStable ? 100 : 0,
      timestamp: analysis.timestamp,
    );

    _scoreHistory.addLast(sample.weightedScore());
    while (_scoreHistory.length > maxFrames) {
      _scoreHistory.removeFirst();
    }

    _issueHistory.addLast(suggestionBundle.issueKey);
    while (_issueHistory.length > maxFrames) {
      _issueHistory.removeFirst();
    }

    _updateStableSuggestion(suggestionBundle);

    final smoothedScore = _weightedAverage(_scoreHistory);
    final previous = _scoreHistory.length > 1
        ? _weightedAverage(_scoreHistory.take(_scoreHistory.length - 1))
        : smoothedScore;

    return SmoothedCameraOutput(
      smoothedScore: smoothedScore,
      scoreDelta: smoothedScore - previous,
      suggestionBundle: _stableSuggestion ?? suggestionBundle,
      qualitySample: sample,
    );
  }

  void _updateStableSuggestion(SuggestionBundle candidate) {
    if (candidate.primary == null) {
      if (_stableSuggestion != null && _issueHistory.length >= 3) {
        final tail = _issueHistory.toList(growable: false)
            .sublist(math.max(0, _issueHistory.length - 3));
        if (tail.every((issue) => issue.isEmpty)) {
          _stableSuggestion = candidate;
        }
      }
      return;
    }

    final tail = _issueHistory.toList(growable: false);
    if (tail.length < 3) {
      return;
    }

    final recent = tail.sublist(tail.length - 3);
    if (recent.every((issue) => issue == candidate.issueKey)) {
      _stableSuggestion = candidate;
    }
  }

  static double _weightedAverage(Iterable<double> values) {
    final list = values.toList(growable: false);
    if (list.isEmpty) return 0;
    var weighted = 0.0;
    var totalWeight = 0.0;
    for (var index = 0; index < list.length; index += 1) {
      final weight = index + 1.0;
      weighted += list[index] * weight;
      totalWeight += weight;
    }
    return weighted / totalWeight;
  }

  static int _poseScore(AiFrameAnalysis analysis) {
    return analysis.score.breakdown['postureAlignment'] ??
        analysis.score.score;
  }

  static int _faceScore(AiFrameAnalysis analysis) {
    return analysis.score.breakdown['faceVisibility'] ??
        analysis.score.breakdown['faceCentered'] ??
        0;
  }
}

class CameraUXState {
  final double smoothedScore;
  final String? primarySuggestion;
  final List<String> secondarySuggestions;
  final bool bestShotFound;
  final bool poseStable;
  final double scoreDelta;
  final FrameQualitySample? currentFrame;
  final FrameQualitySample? bestFrame;

  const CameraUXState({
    required this.smoothedScore,
    required this.primarySuggestion,
    required this.secondarySuggestions,
    required this.bestShotFound,
    required this.poseStable,
    required this.scoreDelta,
    required this.currentFrame,
    required this.bestFrame,
  });

  factory CameraUXState.initial() {
    return const CameraUXState(
      smoothedScore: 0,
      primarySuggestion: null,
      secondarySuggestions: [],
      bestShotFound: false,
      poseStable: false,
      scoreDelta: 0,
      currentFrame: null,
      bestFrame: null,
    );
  }

  int get displayScore => smoothedScore.round().clamp(0, 100);
  bool get hasSuggestions => primarySuggestion != null;
}

class CameraUXController extends ChangeNotifier {
  final SmoothingEngine smoothingEngine;
  final FrameQualityBuffer frameQualityBuffer;

  CameraUXState _state = CameraUXState.initial();

  CameraUXController({
    SmoothingEngine? smoothingEngine,
    FrameQualityBuffer? frameQualityBuffer,
  }) : smoothingEngine = smoothingEngine ?? SmoothingEngine(),
       frameQualityBuffer = frameQualityBuffer ?? FrameQualityBuffer();

  CameraUXState get state => _state;

  void ingest(AiFrameAnalysis analysis) {
    final prioritized = SuggestionPriorityEngine.prioritize(analysis.decision);
    final smoothed = smoothingEngine.smooth(
      analysis: analysis,
      suggestionBundle: prioritized,
    );

    final bestSample = frameQualityBuffer.add(smoothed.qualitySample);
    final bestShotFound =
        frameQualityBuffer.bestShotFound &&
        smoothed.qualitySample.weightedScore() >= 90;

    final nextState = CameraUXState(
      smoothedScore: smoothed.smoothedScore,
      primarySuggestion: smoothed.suggestionBundle.primary,
      secondarySuggestions: smoothed.suggestionBundle.secondary,
      bestShotFound: bestShotFound,
      poseStable: analysis.coach.poseStable,
      scoreDelta: smoothed.scoreDelta,
      currentFrame: smoothed.qualitySample,
      bestFrame: bestSample,
    );

    if (_shouldNotify(nextState)) {
      _state = nextState;
      notifyListeners();
    } else {
      _state = nextState;
    }
  }

  bool _shouldNotify(CameraUXState next) {
    final previous = _state;
    return previous.displayScore != next.displayScore ||
        previous.primarySuggestion != next.primarySuggestion ||
        previous.secondarySuggestions.join('|') !=
            next.secondarySuggestions.join('|') ||
        previous.bestShotFound != next.bestShotFound ||
        previous.poseStable != next.poseStable;
  }
}
