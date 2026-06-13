import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/ai/selfie/auto_retake_controller.dart';
import 'package:snapyo/ai/selfie/best_moment_detector.dart';
import 'package:snapyo/ai/selfie/best_selfie_analyzer.dart';
import 'package:snapyo/ai/selfie/burst_capture_manager.dart';
import 'package:snapyo/ai/selfie/face_enhancement_engine.dart';
import 'package:snapyo/ai/selfie/quality_metrics.dart';
import 'package:snapyo/ai/suggestion_engine.dart';
import 'package:snapyo/features/camera/providers/ai_analysis_provider.dart';
import 'package:snapyo/features/camera/providers/camera_provider.dart';

part 'selfie_providers.g.dart';

// ===== Burst Capture Manager Provider =====

@riverpod
BurstCaptureManager burstCaptureManager(Ref ref) {
  return BurstCaptureManager(
    burstCount: 7,
    intervalBetweenFrames: const Duration(milliseconds: 250),
    storeInMemory: true,
  );
}

// ===== Best Moment Detector Provider =====

@riverpod
BestMomentDetector bestMomentDetector(Ref ref) {
  return BestMomentDetector(stabilityWindowSize: 12);
}

/// Stream of best moment analysis results
@riverpod
Stream<BestMomentResult> bestMomentStream(Ref ref) {
  final detector = ref.watch(bestMomentDetectorProvider);
  final analysis = ref.watch(aiAnalysisProvider);

  if (!analysis.hasValue || analysis.value == null) {
    return const Stream.empty();
  }

  return Stream.value(detector.analyzeFrame(analysis.value!));
}

// ===== Auto-Retake Controller Provider =====

@riverpod
AutoRetakeController autoRetakeController(Ref ref) {
  return AutoRetakeController(
    maxRetries: 3,
    minimumQualityThreshold: 60,
    retryDelay: const Duration(seconds: 2),
  );
}

// ===== Burst Capture Process =====

@riverpod
class SelfieBurstCapture extends _$SelfieBurstCapture {
  List<AiFrameAnalysis> _frameAnalyses = [];

  @override
  FutureOr<BurstCaptureResult?> build() {
    return null;
  }

  /// Start burst capture
  Future<void> startBurst(CameraController controller) async {
    final manager = ref.read(burstCaptureManagerProvider);
    state = const AsyncValue.loading();

    try {
      _frameAnalyses.clear();

      final result = await manager.captureBurst(controller);

      if (result.success) {
        state = AsyncValue.data(result);
      } else {
        state = AsyncValue.error(
          result.error ?? 'Burst capture failed',
          StackTrace.current,
        );
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Add frame analysis for current burst frame
  void addFrameAnalysis(AiFrameAnalysis analysis) {
    _frameAnalyses.add(analysis);
  }

  /// Get stored frame analyses
  List<AiFrameAnalysis> getFrameAnalyses() => _frameAnalyses;

  /// Clear burst data
  void clear() {
    _frameAnalyses.clear();
    state = const AsyncValue.data(null);
  }
}

// ===== Best Selfie Selection =====

@riverpod
class BestSelfieAnalysis extends _$BestSelfieAnalysis {
  @override
  FutureOr<BestSelfieAnalysisResult?> build() {
    return null;
  }

  /// Analyze captured burst frames
  Future<void> analyzeBurst(
    List<BurstFrame> frames,
    List<AiFrameAnalysis> analyses,
  ) async {
    state = const AsyncValue.loading();

    try {
      final result = await BestSelfieAnalyzer.analyzeBurst(frames, analyses);
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Clear analysis
  void clear() {
    state = const AsyncValue.data(null);
  }

  /// Get current result
  BestSelfieAnalysisResult? getResult() => state.valueOrNull;
}

// ===== Face Enhancement Recommendation =====

@riverpod
FutureOr<FaceEnhancementResult> faceEnhancementRecommendation(
  Ref ref,
  AiFrameAnalysis? analysis,
) async {
  if (analysis == null) {
    return FaceEnhancementResult.none();
  }

  final recommendedLevel = FaceEnhancementEngine.recommendEnhancementLevel(
    analysis,
  );
  return FaceEnhancementEngine.createEnhancementResult(
    analysis,
    recommendedLevel,
  );
}

// ===== Auto-Retake Decision =====

@riverpod
class SelfiAutoRetake extends _$SelfiAutoRetake {
  @override
  FutureOr<AutoRetakeDecision?> build() {
    return null;
  }

  /// Evaluate if burst should be retaken
  Future<void> evaluateRetake(BestSelfieAnalysisResult analysis) async {
    state = const AsyncValue.loading();

    try {
      final controller = ref.read(autoRetakeControllerProvider);
      final decision = controller.shouldRetake(analysis);
      state = AsyncValue.data(decision);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Reset retake controller
  void reset() {
    ref.read(autoRetakeControllerProvider).reset();
    state = const AsyncValue.data(null);
  }

  /// Get current decision
  AutoRetakeDecision? getDecision() => state.valueOrNull;
}

// ===== Selfie Quality Analyzer =====

@riverpod
FutureOr<SelfiFrameQuality?> frameSelfieQuality(
  Ref ref,
  AiFrameAnalysis? analysis,
) async {
  if (analysis == null) return null;
  return SelfieQualityAnalyzer.analyzeFrame(analysis);
}

// ===== Combined Selfie Pipeline State =====

@riverpod
class SelfieCapturePipeline extends _$SelfieCapturePipeline {
  @override
  FutureOr<SelfieCapturePipelineState> build() {
    return SelfieCapturePipelineState.initial();
  }

  /// Update pipeline state based on current activity
  void updateState(SelfieCapturePipelineState newState) {
    state = AsyncValue.data(newState);
  }

  /// Get current state
  SelfieCapturePipelineState? getCurrentState() => state.valueOrNull;
}

// ===== Supporting Models =====

/// Represents the state of the entire selfie capture pipeline
class SelfieCapturePipelineState {
  final SelfiePipelinePhase phase;
  final double progress; // 0-1
  final String statusMessage;
  final BurstCaptureResult? burstResult;
  final BestSelfieAnalysisResult? analysisResult;
  final AutoRetakeDecision? retakeDecision;
  final FaceEnhancementResult? enhancementResult;
  final String? error;

  const SelfieCapturePipelineState({
    required this.phase,
    required this.progress,
    required this.statusMessage,
    this.burstResult,
    this.analysisResult,
    this.retakeDecision,
    this.enhancementResult,
    this.error,
  });

  factory SelfieCapturePipelineState.initial() =>
      const SelfieCapturePipelineState(
        phase: SelfiePipelinePhase.idle,
        progress: 0,
        statusMessage: 'Ready',
      );

  factory SelfieCapturePipelineState.capturing() =>
      const SelfieCapturePipelineState(
        phase: SelfiePipelinePhase.capturing,
        progress: 0.25,
        statusMessage: 'Capturing photos...',
      );

  factory SelfieCapturePipelineState.analyzing() =>
      const SelfieCapturePipelineState(
        phase: SelfiePipelinePhase.analyzing,
        progress: 0.5,
        statusMessage: 'Analyzing quality...',
      );

  factory SelfieCapturePipelineState.evaluatingRetake() =>
      const SelfieCapturePipelineState(
        phase: SelfiePipelinePhase.evaluatingRetake,
        progress: 0.75,
        statusMessage: 'Evaluating photos...',
      );

  factory SelfieCapturePipelineState.complete(
    BestSelfieAnalysisResult result,
    FaceEnhancementResult? enhancement,
  ) => SelfieCapturePipelineState(
    phase: SelfiePipelinePhase.complete,
    progress: 1.0,
    statusMessage: 'Complete!',
    analysisResult: result,
    enhancementResult: enhancement,
  );

  factory SelfieCapturePipelineState.error(String message) =>
      SelfieCapturePipelineState(
        phase: SelfiePipelinePhase.error,
        progress: 0,
        statusMessage: 'Error',
        error: message,
      );

  SelfieCapturePipelineState copyWith({
    SelfiePipelinePhase? phase,
    double? progress,
    String? statusMessage,
    BurstCaptureResult? burstResult,
    BestSelfieAnalysisResult? analysisResult,
    AutoRetakeDecision? retakeDecision,
    FaceEnhancementResult? enhancementResult,
    String? error,
  }) => SelfieCapturePipelineState(
    phase: phase ?? this.phase,
    progress: progress ?? this.progress,
    statusMessage: statusMessage ?? this.statusMessage,
    burstResult: burstResult ?? this.burstResult,
    analysisResult: analysisResult ?? this.analysisResult,
    retakeDecision: retakeDecision ?? this.retakeDecision,
    enhancementResult: enhancementResult ?? this.enhancementResult,
    error: error ?? this.error,
  );

  Map<String, dynamic> toJson() => {
    'phase': phase.toString(),
    'progress': progress,
    'statusMessage': statusMessage,
    'error': error,
  };
}

/// Phases in the selfie capture pipeline
enum SelfiePipelinePhase {
  idle,
  capturing,
  analyzing,
  evaluatingRetake,
  complete,
  error,
}
