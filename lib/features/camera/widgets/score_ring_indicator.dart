/// iPhone-style score ring indicator with smooth animation and gradient.

import 'package:flutter/material.dart';
import 'dart:math' as math;

class ScoreRingIndicator extends StatefulWidget {
  final int score; // 0-100
  final bool showLabel;
  final Alignment alignment;

  const ScoreRingIndicator({
    Key? key,
    required this.score,
    this.showLabel = true,
    this.alignment = Alignment.topRight,
  }) : super(key: key);

  @override
  State<ScoreRingIndicator> createState() => _ScoreRingIndicatorState();
}

class _ScoreRingIndicatorState extends State<ScoreRingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<int> _scoreAnimation;
  late int _lastScore;

  @override
  void initState() {
    super.initState();
    _lastScore = widget.score;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scoreAnimation = IntTween(begin: _lastScore, end: widget.score).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
  }

  @override
  void didUpdateWidget(ScoreRingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _lastScore = oldWidget.score;
      _scoreAnimation = IntTween(begin: _lastScore, end: widget.score).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutCubic,
        ),
      );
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
    return Align(
      alignment: widget.alignment,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AnimatedBuilder(
          animation: _scoreAnimation,
          builder: (context, child) {
            final displayScore = _scoreAnimation.value;
            return CustomPaint(
              painter: _ScoreRingPainter(
                score: displayScore,
                showLabel: widget.showLabel,
              ),
              size: const Size(80, 80),
            );
          },
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  final int score;
  final bool showLabel;

  _ScoreRingPainter({required this.score, required this.showLabel});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 3.0;
    final radius = (size.width / 2) - (strokeWidth / 2);

    // Background circle
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    // Score color based on value
    final scoreColor = _getScoreColor(score);

    // Progress arc
    final arcPaint = Paint()
      ..color = scoreColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = (score / 100) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      arcPaint,
    );

    // Score text in center
    if (showLabel) {
      _drawScoreText(canvas, center, score);
    }

    // Glow effect on high scores
    if (score >= 85) {
      _drawGlow(canvas, center, radius, scoreColor);
    }
  }

  void _drawScoreText(Canvas canvas, Offset center, int score) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$score',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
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

  void _drawGlow(Canvas canvas, Offset center, double radius, Color color) {
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(center, radius + 6, glowPaint);
  }

  Color _getScoreColor(int score) {
    if (score < 33) {
      // Red to Orange
      final ratio = score / 33;
      return Color.lerp(
        const Color(0xFFFF3B30),
        const Color(0xFFFF9500),
        ratio,
      )!;
    } else if (score < 66) {
      // Orange to Yellow
      final ratio = (score - 33) / 33;
      return Color.lerp(
        const Color(0xFFFF9500),
        const Color(0xFFFFD60A),
        ratio,
      )!;
    } else {
      // Yellow to Green
      final ratio = (score - 66) / 34;
      return Color.lerp(
        const Color(0xFFFFD60A),
        const Color(0xFF34C759),
        ratio,
      )!;
    }
  }

  @override
  bool shouldRepaint(_ScoreRingPainter oldDelegate) {
    return oldDelegate.score != score;
  }
}

/// Compact score display without ring (for alternative layouts)
class CompactScoreDisplay extends StatelessWidget {
  final int score;

  const CompactScoreDisplay({Key? key, required this.score}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = _getScoreColor(score);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 8),
          Text(
            '$score/100',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score < 33) {
      final ratio = score / 33;
      return Color.lerp(
        const Color(0xFFFF3B30),
        const Color(0xFFFF9500),
        ratio,
      )!;
    } else if (score < 66) {
      final ratio = (score - 33) / 33;
      return Color.lerp(
        const Color(0xFFFF9500),
        const Color(0xFFFFD60A),
        ratio,
      )!;
    } else {
      final ratio = (score - 66) / 34;
      return Color.lerp(
        const Color(0xFFFFD60A),
        const Color(0xFF34C759),
        ratio,
      )!;
    }
  }
}
