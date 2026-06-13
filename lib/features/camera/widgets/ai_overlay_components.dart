/// Minimalistic AI suggestion bubble with smooth animations.

import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class AiSuggestionBubble extends StatefulWidget {
  final String? suggestion;
  final List<String> secondaryHints;
  final Duration fadeDuration;

  const AiSuggestionBubble({
    Key? key,
    required this.suggestion,
    this.secondaryHints = const [],
    this.fadeDuration = const Duration(milliseconds: 300),
  }) : super(key: key);

  @override
  State<AiSuggestionBubble> createState() => _AiSuggestionBubbleState();
}

class _AiSuggestionBubbleState extends State<AiSuggestionBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: widget.fadeDuration,
      vsync: this,
    );

    if (widget.suggestion != null) {
      _fadeController.forward();
    }
  }

  @override
  void didUpdateWidget(AiSuggestionBubble oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.suggestion != widget.suggestion) {
      if (widget.suggestion != null) {
        _fadeController.forward(from: 0);
      } else {
        _fadeController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.suggestion == null) {
      return const SizedBox.shrink();
    }

    return FadeTransition(
      opacity: _fadeController,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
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
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
              if (widget.secondaryHints.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  widget.secondaryHints.join(' • '),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tap-to-focus animation overlay
class FocusIndicatorOverlay extends StatefulWidget {
  final Offset? focusPoint;
  final Duration animationDuration;

  const FocusIndicatorOverlay({
    Key? key,
    this.focusPoint,
    this.animationDuration = const Duration(milliseconds: 400),
  }) : super(key: key);

  @override
  State<FocusIndicatorOverlay> createState() => _FocusIndicatorOverlayState();
}

class _FocusIndicatorOverlayState extends State<FocusIndicatorOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    if (widget.focusPoint != null) {
      _controller.forward().then((_) {
        _controller.reverse();
      });
    }
  }

  @override
  void didUpdateWidget(FocusIndicatorOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.focusPoint != widget.focusPoint &&
        widget.focusPoint != null) {
      _controller.forward(from: 0).then((_) {
        _controller.reverse();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.focusPoint == null) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: widget.focusPoint!.dx - 40,
      top: widget.focusPoint!.dy - 40,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Opacity(
            opacity: 1 - _controller.value,
            child: Transform.scale(
              scale: 0.5 + (_controller.value * 1),
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.8),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Subtle grid overlay (rule of thirds)
class RuleOfThirdsGrid extends CustomPainter {
  final bool visible;
  final Color lineColor;
  final double opacity;

  RuleOfThirdsGrid({
    this.visible = true,
    this.lineColor = Colors.white,
    this.opacity = 0.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;

    final paint = Paint()
      ..color = lineColor.withValues(alpha: opacity)
      ..strokeWidth = 1;

    final thirdWidth = size.width / 3;
    final thirdHeight = size.height / 3;

    // Vertical lines
    canvas.drawLine(
      Offset(thirdWidth, 0),
      Offset(thirdWidth, size.height),
      paint,
    );

    canvas.drawLine(
      Offset(thirdWidth * 2, 0),
      Offset(thirdWidth * 2, size.height),
      paint,
    );

    // Horizontal lines
    canvas.drawLine(
      Offset(0, thirdHeight),
      Offset(size.width, thirdHeight),
      paint,
    );

    canvas.drawLine(
      Offset(0, thirdHeight * 2),
      Offset(size.width, thirdHeight * 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(RuleOfThirdsGrid oldDelegate) {
    return oldDelegate.visible != visible || oldDelegate.opacity != opacity;
  }
}

/// Face center indicator for pose guidance
class FaceCenterIndicator extends CustomPainter {
  final bool poseStable;
  final double opacity;

  FaceCenterIndicator({required this.poseStable, this.opacity = 0.6});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final color = poseStable
        ? const Color(0xFF34C759).withValues(alpha: opacity)
        : const Color(0xFFFF3B30).withValues(alpha: opacity);

    // Center dot
    canvas.drawCircle(center, 3, Paint()..color = color);

    // Subtle crosshair
    final crosshairLength = 20.0;
    final paint = Paint()
      ..color = color.withValues(alpha: opacity * 0.6)
      ..strokeWidth = 0.5;

    canvas.drawLine(
      center - Offset(crosshairLength, 0),
      center + Offset(crosshairLength, 0),
      paint,
    );

    canvas.drawLine(
      center - Offset(0, crosshairLength),
      center + Offset(0, crosshairLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(FaceCenterIndicator oldDelegate) {
    return oldDelegate.poseStable != poseStable;
  }
}

/// Corner focus guides (subtle corner markers)
class CornerFocusGuides extends CustomPainter {
  final bool visible;
  final Color color;
  final double opacity;
  final int cornerSize;

  CornerFocusGuides({
    this.visible = true,
    this.color = Colors.white,
    this.opacity = 0.3,
    this.cornerSize = 30,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;

    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const padding = 20.0;

    // Top-left
    canvas.drawLine(
      const Offset(padding, padding),
      Offset(padding + cornerSize, padding),
      paint,
    );
    canvas.drawLine(
      const Offset(padding, padding),
      Offset(padding, padding + cornerSize),
      paint,
    );

    // Top-right
    canvas.drawLine(
      Offset(size.width - padding, padding),
      Offset(size.width - padding - cornerSize, padding),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - padding, padding),
      Offset(size.width - padding, padding + cornerSize),
      paint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(padding, size.height - padding),
      Offset(padding + cornerSize, size.height - padding),
      paint,
    );
    canvas.drawLine(
      Offset(padding, size.height - padding),
      Offset(padding, size.height - padding - cornerSize),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(size.width - padding, size.height - padding),
      Offset(size.width - padding - cornerSize, size.height - padding),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - padding, size.height - padding),
      Offset(size.width - padding, size.height - padding - cornerSize),
      paint,
    );
  }

  @override
  bool shouldRepaint(CornerFocusGuides oldDelegate) {
    return oldDelegate.visible != visible || oldDelegate.opacity != opacity;
  }
}
