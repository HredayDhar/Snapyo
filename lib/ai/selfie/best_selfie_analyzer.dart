/// Best selfie analyzer - analyzes burst frames and ranks them intelligently.

import 'package:snapyo/ai/selfie/burst_capture_manager.dart';
import 'package:snapyo/ai/selfie/quality_metrics.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

/// Ranked selfie in analysis results
class RankedSelfie {
  final BurstFrame frame;
  final SelfiFrameQuality quality;
  final int rank; // 1-based ranking
  final int score; // 0-100

  RankedSelfie({
    required this.frame,
    required this.quality,
    required this.rank,
    required this.score,
  });

  Map<String, dynamic> toJson() => {
    'frame': frame.toJson(),
    'quality': quality.toJson(),
    'rank': rank,
    'score': score,
  };
}

/// Analysis result for burst selfies
class BestSelfieAnalysisResult {
  final RankedSelfie bestSelfie;
  final List<RankedSelfie> rankedSelfies;
  final BurstAnalysisStats stats;
  final bool isHighQuality; // Best score > 75
  final String recommendation; // User-facing recommendation

  BestSelfieAnalysisResult({
    required this.bestSelfie,
    required this.rankedSelfies,
    required this.stats,
    required this.isHighQuality,
    required this.recommendation,
  });

  Map<String, dynamic> toJson() => {
    'bestSelfie': bestSelfie.toJson(),
    'rankedSelfies': rankedSelfies.map((s) => s.toJson()).toList(),
    'stats': stats.toJson(),
    'isHighQuality': isHighQuality,
    'recommendation': recommendation,
  };
}

/// Statistics about burst analysis
class BurstAnalysisStats {
  final int totalFrames;
  final int validFrames; // Frames with face detected
  final double averageScore;
  final int maxScore;
  final int minScore;
  final int medianScore;
  final int framesAbove75;
  final int framesAbove85;
  final String topIssue; // Most common issue

  BurstAnalysisStats({
    required this.totalFrames,
    required this.validFrames,
    required this.averageScore,
    required this.maxScore,
    required this.minScore,
    required this.medianScore,
    required this.framesAbove75,
    required this.framesAbove85,
    required this.topIssue,
  });

  Map<String, dynamic> toJson() => {
    'totalFrames': totalFrames,
    'validFrames': validFrames,
    'averageScore': averageScore.toStringAsFixed(1),
    'maxScore': maxScore,
    'minScore': minScore,
    'medianScore': medianScore,
    'framesAbove75': framesAbove75,
    'framesAbove85': framesAbove85,
    'topIssue': topIssue,
  };
}

/// Analyzer for burst selfies
class BestSelfieAnalyzer {
  /// Analyze burst frames and select best selfie
  static Future<BestSelfieAnalysisResult> analyzeBurst(
    List<BurstFrame> frames,
    List<AiFrameAnalysis> analyses,
  ) async {
    if (frames.isEmpty || analyses.isEmpty) {
      throw Exception('No frames to analyze');
    }

    if (frames.length != analyses.length) {
      throw Exception('Frame and analysis count mismatch');
    }

    // Analyze each frame
    final rankedSelfies = <RankedSelfie>[];

    for (int i = 0; i < frames.length; i++) {
      final quality = SelfieQualityAnalyzer.analyzeFrame(
        analyses[i],
        frameId: frames[i].frameId,
      );

      rankedSelfies.add(
        RankedSelfie(
          frame: frames[i],
          quality: quality,
          rank: 0, // Will be set after sorting
          score: quality.finalScore,
        ),
      );
    }

    // Sort by score descending
    rankedSelfies.sort((a, b) => b.score.compareTo(a.score));

    // Update ranks
    for (int i = 0; i < rankedSelfies.length; i++) {
      rankedSelfies[i] = RankedSelfie(
        frame: rankedSelfies[i].frame,
        quality: rankedSelfies[i].quality,
        rank: i + 1,
        score: rankedSelfies[i].score,
      );
    }

    // Select best selfie
    final bestSelfie = rankedSelfies[0];

    // Calculate statistics
    final stats = _calculateStats(rankedSelfies);

    // Generate recommendation
    final recommendation = _generateRecommendation(bestSelfie, stats);

    return BestSelfieAnalysisResult(
      bestSelfie: bestSelfie,
      rankedSelfies: rankedSelfies,
      stats: stats,
      isHighQuality: bestSelfie.score > 75,
      recommendation: recommendation,
    );
  }

  /// Calculate analysis statistics
  static BurstAnalysisStats _calculateStats(List<RankedSelfie> selfies) {
    final scores = selfies.map((s) => s.score).toList();
    final validFrames = selfies.where((s) => s.score > 0).length;

    // Calculate average
    final avgScore = scores.isEmpty
        ? 0.0
        : scores.reduce((a, b) => a + b) / scores.length;

    // Calculate median
    scores.sort();
    final median = scores.length % 2 == 0
        ? ((scores[scores.length ~/ 2 - 1] + scores[scores.length ~/ 2]) / 2)
              .toInt()
        : scores[scores.length ~/ 2];

    // Count frames above thresholds
    final above75 = scores.where((s) => s > 75).length;
    final above85 = scores.where((s) => s > 85).length;

    // Find top issue
    final allIssues = <String>[];
    for (final selfie in selfies) {
      allIssues.addAll(selfie.quality.issues);
    }

    final topIssue = _getMostCommonString(allIssues) ?? 'None detected';

    return BurstAnalysisStats(
      totalFrames: selfies.length,
      validFrames: validFrames,
      averageScore: avgScore,
      maxScore: scores.isEmpty ? 0 : scores.reduce((a, b) => a > b ? a : b),
      minScore: scores.isEmpty ? 0 : scores.reduce((a, b) => a < b ? a : b),
      medianScore: median,
      framesAbove75: above75,
      framesAbove85: above85,
      topIssue: topIssue,
    );
  }

  /// Generate user-facing recommendation
  static String _generateRecommendation(
    RankedSelfie best,
    BurstAnalysisStats stats,
  ) {
    if (best.score > 90) {
      return '✨ Excellent selfie! Photo is perfect.';
    } else if (best.score > 80) {
      return '😊 Great selfie! Use this one.';
    } else if (best.score > 70) {
      return '👍 Good selfie. Room for improvement: ${best.quality.issues.firstOrNull ?? 'try again'}';
    } else if (best.score > 60) {
      return '📸 Usable selfie. Consider: ${best.quality.issues.join(', ')}';
    } else if (stats.framesAbove75 == 0) {
      return '🔄 No great shots. Retake to get better results.';
    } else {
      return '📱 Take more shots for better quality.';
    }
  }

  /// Get most common string from list
  static String? _getMostCommonString(List<String> strings) {
    if (strings.isEmpty) return null;

    final counts = <String, int>{};
    for (final str in strings) {
      counts[str] = (counts[str] ?? 0) + 1;
    }

    String? mostCommon;
    int maxCount = 0;

    counts.forEach((str, count) {
      if (count > maxCount) {
        maxCount = count;
        mostCommon = str;
      }
    });

    return mostCommon;
  }

  /// Filter frames by quality threshold
  static List<RankedSelfie> filterByQuality(
    List<RankedSelfie> selfies,
    int minimumScore,
  ) {
    return selfies.where((s) => s.score >= minimumScore).toList();
  }

  /// Get diversity score (how different are top frames?)
  static double calculateDiversity(List<RankedSelfie> selfies, int topN) {
    if (selfies.length < topN) topN = selfies.length;

    final topFrames = selfies.take(topN).toList();
    if (topFrames.length < 2) return 1.0;

    double totalDifference = 0;
    int comparisons = 0;

    for (int i = 0; i < topFrames.length; i++) {
      for (int j = i + 1; j < topFrames.length; j++) {
        final q1 = topFrames[i].quality;
        final q2 = topFrames[j].quality;

        // Calculate differences in key metrics
        final faceDiff = (q1.faceCenteredness - q2.faceCenteredness).abs();
        final sizeDiff = (q1.faceSize - q2.faceSize).abs();
        final tiltDiff = (q1.headTilt - q2.headTilt).abs() / 90;

        totalDifference += (faceDiff + sizeDiff + tiltDiff) / 3;
        comparisons++;
      }
    }

    return comparisons > 0 ? totalDifference / comparisons : 1.0;
  }
}

extension on List {
  get firstOrNull => isEmpty ? null : first;
}
