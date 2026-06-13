import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Renders smooth, non-flickering AI score ring with animations
class AnimatedScoreRingPainter extends CustomPainter {
  final int score;
  final Color color;
  final double opacity;
  final bool isStable;
  final bool bestShotFound;

  const AnimatedScoreRingPainter({
    required this.score,
    required this.color,
    required this.opacity,
    required this.isStable,
    required this.bestShotFound,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.0;
    const radius = 35.0;

    final center = Offset(size.width / 2, size.height / 2);

    // Background circle (subtle)
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    // Animated arc for score
    final arcPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = (score / 100.0) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      arcPaint,
    );

    // Pulsing outer ring if best shot found
    if (bestShotFound) {
      final pulseOpacity =
          0.3 + (0.2 * math.sin(DateTime.now().millisecondsSinceEpoch / 200));
      final pulsePaint = Paint()
        ..color = color.withValues(alpha: pulseOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawCircle(center, radius + 8, pulsePaint);
    }

    // Score text in center
    _drawScoreText(canvas, center, score);
  }

  void _drawScoreText(Canvas canvas, Offset center, int score) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$score',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(AnimatedScoreRingPainter oldDelegate) {
    return oldDelegate.score != score ||
        oldDelegate.opacity != opacity ||
        oldDelegate.bestShotFound != bestShotFound ||
        oldDelegate.isStable != isStable;
  }
}

/// Smooth suggestion bubble with fade animations
class AnimatedSuggestionBubble extends StatefulWidget {
  final String? suggestion;
  final List<String> secondarySuggestions;
  final double opacity;
  final bool isStable;

  const AnimatedSuggestionBubble({
    Key? key,
    required this.suggestion,
    required this.secondarySuggestions,
    required this.opacity,
    required this.isStable,
  }) : super(key: key);

  @override
  State<AnimatedSuggestionBubble> createState() =>
      _AnimatedSuggestionBubbleState();
}

class _AnimatedSuggestionBubbleState extends State<AnimatedSuggestionBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(AnimatedSuggestionBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.suggestion != widget.suggestion) {
      _animationController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.suggestion == null) {
      return const SizedBox.shrink();
    }

    return Opacity(
      opacity: widget.opacity,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
            backdropFilter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.suggestion!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),
              if (widget.secondarySuggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  widget.secondarySuggestions.join(' • '),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle focus guide overlay
class FocusGuideOverlay extends CustomPainter {
  final bool visible;
  final bool poseStable;

  const FocusGuideOverlay({required this.visible, required this.poseStable});

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;

    final center = Offset(size.width / 2, size.height / 2);
    const cornerSize = 16.0;
    const spacing = 60.0;

    // Subtle color based on stability
    final color = poseStable
        ? const Color(0xFF34C759).withValues(alpha: 0.3)
        : const Color(0xFFFF3B30).withValues(alpha: 0.3);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw corner brackets
    final corners = [
      // Top-left
      (Offset(center.dx - spacing, center.dy - spacing), 0),
      // Top-right
      (Offset(center.dx + spacing, center.dy - spacing), math.pi / 2),
      // Bottom-left
      (Offset(center.dx - spacing, center.dy + spacing), -math.pi / 2),
      // Bottom-right
      (Offset(center.dx + spacing, center.dy + spacing), math.pi),
    ];

    for (final (corner, angle) in corners) {
      canvas.save();
      canvas.translate(corner.dx, corner.dy);
      canvas.rotate(angle);

      // Horizontal line
      canvas.drawLine(const Offset(0, 0), const Offset(cornerSize, 0), paint);

      // Vertical line
      canvas.drawLine(const Offset(0, 0), const Offset(0, cornerSize), paint);

      canvas.restore();
    }

    // Center dot
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 2.5, dotPaint);
  }

  @override
  bool shouldRepaint(FocusGuideOverlay oldDelegate) {
    return oldDelegate.visible != visible ||
        oldDelegate.poseStable != poseStable;
  }
}

/// Best shot indicator with pulsing animation
class BestShotIndicator extends StatefulWidget {
  final bool visible;

  const BestShotIndicator({Key? key, required this.visible}) : super(key: key);

  @override
  State<BestShotIndicator> createState() => _BestShotIndicatorState();
}

class _BestShotIndicatorState extends State<BestShotIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    if (widget.visible) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(BestShotIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      _pulseController.repeat();
    } else if (!widget.visible && oldWidget.visible) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) {
      return const SizedBox.shrink();
    }

    return ScaleTransition(
      scale: Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF34C759).withValues(alpha: 0.2),
          border: Border.all(color: const Color(0xFF34C759), width: 1.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: Color(0xFF34C759), size: 16),
            SizedBox(width: 8),
            Text(
              'Best Shot',
              style: TextStyle(
                color: Color(0xFF34C759),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stability indicator (subtle pulse when stable)
class PoseStabilityIndicator extends CustomPainter {
  final bool isStable;
  final double opacity;

  const PoseStabilityIndicator({required this.isStable, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    if (!isStable) return;

    final center = Offset(size.width / 2, size.height / 2);
    const dotRadius = 4.0;

    final paint = Paint()
      ..color = const Color(0xFF34C759).withValues(alpha: opacity * 0.6)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, dotRadius, paint);
  }

  @override
  bool shouldRepaint(PoseStabilityIndicator oldDelegate) {
    return oldDelegate.isStable != isStable || oldDelegate.opacity != opacity;
  }
}
