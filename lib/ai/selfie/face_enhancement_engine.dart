/// Face enhancement engine - natural image improvement for captured selfies.

import 'package:snapyo/ai/suggestion_engine.dart';

/// Face enhancement result
class FaceEnhancementResult {
  final bool applied; // Whether enhancement was applied
  final List<String> improvements; // What was improved
  final EnhancementLevel level; // light, medium, natural
  final double improvementScore; // 0-100: how much improved

  FaceEnhancementResult({
    required this.applied,
    required this.improvements,
    required this.level,
    required this.improvementScore,
  });

  factory FaceEnhancementResult.none() => FaceEnhancementResult(
    applied: false,
    improvements: [],
    level: EnhancementLevel.natural,
    improvementScore: 0,
  );

  Map<String, dynamic> toJson() => {
    'applied': applied,
    'improvements': improvements,
    'level': level.toString(),
    'improvementScore': improvementScore.toStringAsFixed(1),
  };
}

/// Face enhancement levels
enum EnhancementLevel {
  light, // Minimal enhancement
  medium, // Balanced enhancement
  natural, // As-is, no enhancement (default)
}

/// Parameters for face enhancement
class EnhancementParams {
  // Brightness adjustment (-50 to +50)
  final int brightnessBias;

  // Contrast adjustment (-30 to +30)
  final int contrastBias;

  // Saturation adjustment (-30 to +30)
  final int saturationBias;

  // Sharpness adjustment (0 to 100)
  final int sharpeningAmount;

  // Skin smoothing (0-50: 0 = none, 50 = heavy)
  final int skinSmoothingAmount;

  // White balance color shift (neutral, warm, cool)
  final String whiteBalanceMode;

  // Eye brightening (0-100)
  final int eyeBrightening;

  // Shadow lifting (0-30)
  final int shadowLifting;

  const EnhancementParams({
    this.brightnessBias = 0,
    this.contrastBias = 0,
    this.saturationBias = 0,
    this.sharpeningAmount = 0,
    this.skinSmoothingAmount = 0,
    this.whiteBalanceMode = 'neutral',
    this.eyeBrightening = 0,
    this.shadowLifting = 0,
  });

  /// Create params for light enhancement
  factory EnhancementParams.light() => const EnhancementParams(
    brightnessBias: 5,
    contrastBias: 8,
    sharpeningAmount: 5,
    skinSmoothingAmount: 5,
    eyeBrightening: 10,
    shadowLifting: 5,
  );

  /// Create params for medium enhancement
  factory EnhancementParams.medium() => const EnhancementParams(
    brightnessBias: 10,
    contrastBias: 15,
    saturationBias: 5,
    sharpeningAmount: 12,
    skinSmoothingAmount: 15,
    eyeBrightening: 20,
    shadowLifting: 10,
  );

  /// Create natural (no) enhancement
  factory EnhancementParams.natural() => const EnhancementParams();

  Map<String, dynamic> toJson() => {
    'brightnessBias': brightnessBias,
    'contrastBias': contrastBias,
    'saturationBias': saturationBias,
    'sharpeningAmount': sharpeningAmount,
    'skinSmoothingAmount': skinSmoothingAmount,
    'whiteBalanceMode': whiteBalanceMode,
    'eyeBrightening': eyeBrightening,
    'shadowLifting': shadowLifting,
  };
}

/// Face enhancement engine
class FaceEnhancementEngine {
  /// Recommend enhancement level based on analysis
  static EnhancementLevel recommendEnhancementLevel(AiFrameAnalysis analysis) {
    final lightingQuality = analysis.lightingQuality;
    final brightness = (lightingQuality / 100.0).clamp(0, 1);

    // Recommend based on lighting
    if (brightness < 0.4) {
      return EnhancementLevel.medium; // Needs significant boost
    } else if (brightness < 0.6) {
      return EnhancementLevel.light; // Needs minor boost
    } else {
      return EnhancementLevel.natural; // Good as-is
    }
  }

  /// Analyze what enhancements would help
  static List<String> suggestedEnhancements(AiFrameAnalysis analysis) {
    final suggestions = <String>[];
    final lightingQuality = analysis.lightingQuality;
    final blur = analysis.composition.blur;

    if (lightingQuality < 40) {
      suggestions.add('Brightness correction');
    }

    if (lightingQuality < 50) {
      suggestions.add('Shadow lifting');
    }

    if (blur > 0.2) {
      suggestions.add('Sharpening');
    }

    // Check for skin tone adjustments needed
    final face = analysis.face;
    if (face != null && face.isDetected) {
      // Could analyze face color/saturation here
      suggestions.add('White balance adjustment');
    }

    return suggestions;
  }

  /// Generate enhancement params based on analysis
  static EnhancementParams generateEnhancementParams(
    AiFrameAnalysis analysis, {
    EnhancementLevel level = EnhancementLevel.natural,
  }) {
    if (level == EnhancementLevel.natural) {
      return EnhancementParams.natural();
    }

    final lightingQuality = analysis.lightingQuality;
    final blur = analysis.composition.blur;
    final face = analysis.face;

    // Base parameters
    int brightnessBias = 0;
    int contrastBias = 0;
    int saturationBias = 0;
    int sharpeningAmount = 0;
    int skinSmoothingAmount = 0;
    int eyeBrightening = 0;
    int shadowLifting = 0;

    // Calculate brightness adjustment needed
    if (lightingQuality < 50) {
      brightnessBias =
          (((50 - lightingQuality) / 50) *
                  (level == EnhancementLevel.medium ? 20 : 10))
              .toInt();
    } else if (lightingQuality > 80) {
      brightnessBias = -5; // Slight reduction for overexposed
    }

    // Contrast enhancement
    if (level == EnhancementLevel.light) {
      contrastBias = 8;
    } else if (level == EnhancementLevel.medium) {
      contrastBias = 15;
    }

    // Sharpening based on blur
    if (blur > 0.2) {
      sharpeningAmount = (blur * (level == EnhancementLevel.medium ? 20 : 10))
          .toInt();
    } else {
      sharpeningAmount = level == EnhancementLevel.medium ? 12 : 5;
    }

    // Skin smoothing (gentle)
    if (face?.isDetected ?? false) {
      skinSmoothingAmount = level == EnhancementLevel.medium ? 15 : 5;
      eyeBrightening = level == EnhancementLevel.medium ? 20 : 10;
    }

    // Shadow lifting for dark images
    if (lightingQuality < 40) {
      shadowLifting = level == EnhancementLevel.medium ? 15 : 8;
    }

    // Slight saturation boost for color vibrancy
    if (level == EnhancementLevel.medium) {
      saturationBias = 5;
    }

    return EnhancementParams(
      brightnessBias: brightnessBias.clamp(-50, 50),
      contrastBias: contrastBias.clamp(-30, 30),
      saturationBias: saturationBias.clamp(-30, 30),
      sharpeningAmount: sharpeningAmount.clamp(0, 100),
      skinSmoothingAmount: skinSmoothingAmount.clamp(0, 50),
      eyeBrightening: eyeBrightening.clamp(0, 100),
      shadowLifting: shadowLifting.clamp(0, 30),
    );
  }

  /// Create enhancement result
  static FaceEnhancementResult createEnhancementResult(
    AiFrameAnalysis analysis,
    EnhancementLevel level,
  ) {
    if (level == EnhancementLevel.natural) {
      return FaceEnhancementResult.none();
    }

    final params = generateEnhancementParams(analysis, level: level);
    final improvements = _getAppliedImprovements(params);

    // Calculate improvement score
    double improvementScore = 0;
    if (analysis.lightingQuality < 50) improvementScore += 25;
    if (analysis.composition.blur > 0.2) improvementScore += 15;
    if (analysis.face?.isDetected ?? false) improvementScore += 20;

    improvementScore = improvementScore.clamp(0, 100);

    return FaceEnhancementResult(
      applied: true,
      improvements: improvements,
      level: level,
      improvementScore: improvementScore,
    );
  }

  /// Get list of applied improvements
  static List<String> _getAppliedImprovements(EnhancementParams params) {
    final improvements = <String>[];

    if (params.brightnessBias > 0) {
      improvements.add('Improved brightness');
    } else if (params.brightnessBias < 0) {
      improvements.add('Reduced overexposure');
    }

    if (params.contrastBias > 0) {
      improvements.add('Enhanced contrast');
    }

    if (params.sharpeningAmount > 0) {
      improvements.add('Sharpened details');
    }

    if (params.skinSmoothingAmount > 0) {
      improvements.add('Gentle skin smoothing');
    }

    if (params.eyeBrightening > 0) {
      improvements.add('Brightened eyes');
    }

    if (params.shadowLifting > 0) {
      improvements.add('Lifted shadows');
    }

    if (params.saturationBias > 0) {
      improvements.add('Enhanced colors');
    }

    return improvements;
  }

  /// Validate enhancement params
  static bool isValidEnhancement(EnhancementParams params) {
    return params.brightnessBias >= -50 &&
        params.brightnessBias <= 50 &&
        params.contrastBias >= -30 &&
        params.contrastBias <= 30 &&
        params.saturationBias >= -30 &&
        params.saturationBias <= 30 &&
        params.sharpeningAmount >= 0 &&
        params.sharpeningAmount <= 100 &&
        params.skinSmoothingAmount >= 0 &&
        params.skinSmoothingAmount <= 50 &&
        params.eyeBrightening >= 0 &&
        params.eyeBrightening <= 100 &&
        params.shadowLifting >= 0 &&
        params.shadowLifting <= 30;
  }

  /// Calculate enhancement strength (0-1)
  static double calculateEnhancementStrength(EnhancementParams params) {
    int totalChange = 0;

    totalChange += params.brightnessBias.abs();
    totalChange += params.contrastBias.abs();
    totalChange += params.saturationBias.abs();
    totalChange += params.sharpeningAmount;
    totalChange += params.skinSmoothingAmount;
    totalChange += params.eyeBrightening;
    totalChange += params.shadowLifting;

    const maxTotal = 50 + 30 + 30 + 100 + 50 + 100 + 30;

    return (totalChange / maxTotal).clamp(0, 1);
  }
}
