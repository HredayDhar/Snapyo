/// Advanced gesture handling and animation utilities for iPhone-style camera UX.

import 'package:flutter/material.dart';

/// Mixin for gesture handling (tap to focus, pinch zoom, etc.)
mixin GestureHandlersMixin {
  /// Handle tap to focus gesture
  Offset? handleTapToFocus(TapDownDetails details, Size screenSize) {
    final position = details.localPosition;

    // Clamp to screen bounds
    final x = position.dx.clamp(0, screenSize.width);
    final y = position.dy.clamp(0, screenSize.height);

    return Offset(x, y);
  }

  /// Handle pinch zoom gesture
  double handlePinchZoom({
    required double oldScale,
    required ScaleUpdateDetails details,
    double minZoom = 0.5,
    double maxZoom = 3.0,
  }) {
    double newScale = oldScale / details.scale;
    return newScale.clamp(minZoom, maxZoom);
  }

  /// Handle horizontal swipe for mode switching
  CameraGestureDirection? handleHorizontalSwipe({
    required double primaryDelta,
    double swipeThreshold = 50,
  }) {
    if (primaryDelta.abs() > swipeThreshold) {
      return primaryDelta > 0
          ? CameraGestureDirection.right
          : CameraGestureDirection.left;
    }
    return null;
  }

  /// Handle vertical swipe for exposure adjustment
  double handleVerticalSwipe({
    required double delta,
    required double currentExposure,
    double minExposure = -2.0,
    double maxExposure = 2.0,
  }) {
    // Sensitivity: 1 pixel = 0.02 exposure value
    final exposureChange = -delta * 0.02;
    return (currentExposure + exposureChange).clamp(minExposure, maxExposure);
  }
}

enum CameraGestureDirection { left, right, up, down }

/// Animation curve utilities
class CameraAnimationCurves {
  // Smooth, responsive curves matching iOS
  static const Curve capturePress = Curves.easeOut;
  static const Curve scoreRing = Curves.easeOutCubic;
  static const Curve suggestionFade = Curves.easeInOutCubic;
  static const Curve modeSwitch = Curves.easeInOut;
  static const Curve focusIndicator = Curves.easeOut;

  // Custom curves
  static final Curve snapCurve = Cubic(0.17, 0.67, 0.83, 0.67);
  static final Curve smoothCurve = Cubic(0.25, 0.46, 0.45, 0.94);
}

/// Animation duration utilities
class CameraAnimationDurations {
  static const Duration veryFast = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration standard = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration verySlow = Duration(milliseconds: 600);

  // Component-specific durations
  static const Duration capturePress = Duration(milliseconds: 150);
  static const Duration scoreAnimation = Duration(milliseconds: 400);
  static const Duration suggestionFade = Duration(milliseconds: 300);
  static const Duration focusIndicator = Duration(milliseconds: 400);
  static const Duration modeTransition = Duration(milliseconds: 300);
}

/// Reusable transition widgets
class CameraTransitions {
  /// Smooth scale transition with customizable curve
  static Widget scaleTransition({
    required Animation<double> animation,
    required Widget child,
    double begin = 0.8,
    double end = 1.0,
    Curve curve = Curves.easeOut,
  }) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: begin,
        end: end,
      ).animate(CurvedAnimation(parent: animation, curve: curve)),
      child: child,
    );
  }

  /// Smooth fade transition
  static Widget fadeTransition({
    required Animation<double> animation,
    required Widget child,
    double begin = 0.0,
    double end = 1.0,
    Curve curve = Curves.easeOut,
  }) {
    return FadeTransition(
      opacity: Tween<double>(
        begin: begin,
        end: end,
      ).animate(CurvedAnimation(parent: animation, curve: curve)),
      child: child,
    );
  }

  /// Combined fade + scale transition (for suggestion bubbles)
  static Widget fadeScaleTransition({
    required Animation<double> animation,
    required Widget child,
    double scaleBeg = 0.8,
    double scaleEnd = 1.0,
    Curve curve = Curves.easeOut,
  }) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(
          begin: scaleBeg,
          end: scaleEnd,
        ).animate(CurvedAnimation(parent: animation, curve: curve)),
        child: child,
      ),
    );
  }

  /// Slide transition (for mode selector)
  static Widget slideTransition({
    required Animation<double> animation,
    required Widget child,
    Offset begin = const Offset(0, 1),
    Offset end = Offset.zero,
    Curve curve = Curves.easeOut,
  }) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: begin,
        end: end,
      ).animate(CurvedAnimation(parent: animation, curve: curve)),
      child: child,
    );
  }

  /// Rotation transition (for flip button)
  static Widget rotationTransition({
    required Animation<double> animation,
    required Widget child,
    Curve curve = Curves.easeInOut,
  }) {
    return RotationTransition(turns: animation, child: child);
  }
}

/// Utility class for haptic feedback
class CameraHaptics {
  static Future<void> lightTap() async {
    // Use if flutter/services is imported
    // await HapticFeedback.lightImpact();
  }

  static Future<void> mediumTap() async {
    // await HapticFeedback.mediumImpact();
  }

  static Future<void> heavyTap() async {
    // await HapticFeedback.heavyImpact();
  }

  static Future<void> selectionTap() async {
    // await HapticFeedback.selectionClick();
  }

  static Future<void> success() async {
    // Pattern: medium + light
    // await HapticFeedback.mediumImpact();
    // await Future.delayed(Duration(milliseconds: 50));
    // await HapticFeedback.lightImpact();
  }

  static Future<void> error() async {
    // Pattern: heavy + heavy
    // await HapticFeedback.heavyImpact();
    // await Future.delayed(Duration(milliseconds: 100));
    // await HapticFeedback.heavyImpact();
  }
}

/// Layout utility for iPhone-safe UI
class CameraLayoutUtilities {
  /// Calculate safe area insets
  static EdgeInsets getSafeAreaInsets(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    return mediaQuery.padding;
  }

  /// Get usable screen size (excluding notch/safe area)
  static Size getUsableScreenSize(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final padding = mediaQuery.padding;

    return Size(
      mediaQuery.size.width,
      mediaQuery.size.height - padding.top - padding.bottom,
    );
  }

  /// Check if device is in landscape
  static bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  /// Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    return EdgeInsets.symmetric(
      horizontal: isLandscape ? 32 : 16,
      vertical: isLandscape ? 16 : 20,
    );
  }

  /// Get responsive font size
  static double getResponsiveFontSize({
    required BuildContext context,
    double baseSize = 16,
    double minSize = 12,
    double maxSize = 32,
  }) {
    final textScaleFactor = MediaQuery.of(context).textScaleFactor;
    return (baseSize * textScaleFactor).clamp(minSize, maxSize);
  }

  /// Get responsive button size
  static Size getResponsiveButtonSize(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    return isLandscape ? const Size(60, 60) : const Size(72, 72);
  }
}

/// Color utility functions
class CameraColorUtilities {
  /// Get adaptive color based on score
  static Color getScoreColor(int score) {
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

  /// Get status color (stability indicator)
  static Color getStatusColor(bool isStable) {
    return isStable
        ? const Color(0xFF34C759) // Green
        : const Color(0xFFFF3B30); // Red
  }

  /// Get semi-transparent black for overlays
  static Color getOverlayColor({double opacity = 0.3}) {
    return Colors.black.withValues(alpha: opacity);
  }

  /// Get semi-transparent white for highlights
  static Color getHighlightColor({double opacity = 0.2}) {
    return Colors.white.withValues(alpha: opacity);
  }
}

/// Animation builder helper
class AnimatedValueBuilder<T> extends StatefulWidget {
  final T initialValue;
  final Duration duration;
  final Curve curve;
  final Widget Function(BuildContext context, T value) builder;

  const AnimatedValueBuilder({
    Key? key,
    required this.initialValue,
    required this.duration,
    required this.curve,
    required this.builder,
  }) : super(key: key);

  @override
  State<AnimatedValueBuilder<T>> createState() =>
      _AnimatedValueBuilderState<T>();
}

class _AnimatedValueBuilderState<T> extends State<AnimatedValueBuilder<T>>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, widget.initialValue);
  }
}

/// Responsive text widget
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double minFontSize;
  final double maxFontSize;

  const ResponsiveText(
    this.text, {
    Key? key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.minFontSize = 12,
    this.maxFontSize = 32,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final baseFontSize = style?.fontSize ?? 16;
    final scaledSize = (baseFontSize * MediaQuery.of(context).textScaleFactor)
        .clamp(minFontSize, maxFontSize);

    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(fontSize: scaledSize),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Smooth interpolation utility
class SmoothInterpolation {
  /// Interpolate between two values smoothly
  static double lerp({
    required double from,
    required double to,
    required double t,
    Curve curve = Curves.easeInOut,
  }) {
    final curveT = curve.transform(t);
    return from + (to - from) * curveT;
  }

  /// Ease-in-out smoothing
  static double smoothstep(double t) {
    return t < 0.5 ? 2.0 * t * t : -1.0 + (4.0 - 2.0 * t) * t;
  }

  /// Custom easing function for score animations
  static double scoreEasing(double t) {
    // Cubic easing for snappy but smooth feel
    return t < 0.5 ? 4.0 * t * t * t : 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0;
  }
}

double pow(double base, double exponent) {
  return base * base;
}
