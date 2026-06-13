/// Production-quality skeleton overlay with subtle design for pose visualization.

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class OptimizedSkeletonOverlay extends CustomPainter {
  final dynamic poseData; // MediaPipe pose data
  final Size frameSize;
  final CameraLensDirection lensDirection;
  final bool enableGlow;
  final double opacity;
  final bool enableMajorPointsOnly;

  OptimizedSkeletonOverlay({
    required this.poseData,
    required this.frameSize,
    required this.lensDirection,
    this.enableGlow = true,
    this.opacity = 0.4,
    this.enableMajorPointsOnly = false,
  });

  // Connection pairs for skeleton structure
  static const List<(int, int)> connections = [
    // Head
    (0, 1),
    (0, 2),
    (0, 4),
    (1, 3),
    (2, 4),
    (5, 6),
    (5, 7),
    (7, 9),
    (6, 8),
    (8, 10),
    // Body
    (5, 11), (6, 12), (11, 12), (11, 13), (13, 15), (12, 14), (14, 16),
    // Legs
    (11, 23), (12, 24), (23, 25), (25, 27), (24, 26), (26, 28),
  ];

  // Major points for simplified skeleton
  static const List<int> majorPoints = [
    0, // nose
    5, // left shoulder
    6, // right shoulder
    11, // left hip
    12, // right hip
    15, // left ankle
    16, // right ankle
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (poseData == null) return;

    try {
      _drawSkeleton(canvas, size);
      _drawMajorPoints(canvas, size);
    } catch (e) {
      // Silently handle paint errors
    }
  }

  void _drawSkeleton(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.5;

    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.3)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 5;

    final connectionsToRender = enableMajorPointsOnly
        ? _filterMajorConnections()
        : connections;

    for (final (fromIdx, toIdx) in connectionsToRender) {
      final from = _getLandmarkPosition(fromIdx, size);
      final to = _getLandmarkPosition(toIdx, size);

      if (from != null &&
          to != null &&
          _isValidPoint(from) &&
          _isValidPoint(to)) {
        // Draw glow
        if (enableGlow) {
          canvas.drawLine(from, to, glowPaint);
        }

        // Draw line
        canvas.drawLine(from, to, linePaint);
      }
    }
  }

  void _drawMajorPoints(Canvas canvas, Size size) {
    final pointPaint = Paint()
      ..color = Colors.lightBlueAccent.withValues(alpha: opacity * 0.8)
      ..style = PaintingStyle.fill;

    final haloPaint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.2)
      ..style = PaintingStyle.fill;

    for (final pointIdx in majorPoints) {
      final point = _getLandmarkPosition(pointIdx, size);

      if (point != null && _isValidPoint(point)) {
        // Draw halo
        canvas.drawCircle(point, 5, haloPaint);

        // Draw point
        canvas.drawCircle(point, 2.5, pointPaint);
      }
    }
  }

  Offset? _getLandmarkPosition(int landmarkIndex, Size size) {
    try {
      // This expects the pose data to have landmarks property
      // Adjust based on your actual pose data structure
      final landmarks = poseData?.landmarks;
      if (landmarks == null || landmarks.length <= landmarkIndex) {
        return null;
      }

      final landmark = landmarks[landmarkIndex];
      if (landmark == null) return null;

      // Handle different coordinate systems
      double x = landmark.x ?? landmark.position?.dx ?? 0;
      double y = landmark.y ?? landmark.position?.dy ?? 0;

      // Flip for front camera
      if (lensDirection == CameraLensDirection.front) {
        x = frameSize.width - x;
      }

      // Scale to canvas size
      final scaledX = (x / frameSize.width) * size.width;
      final scaledY = (y / frameSize.height) * size.height;

      return Offset(scaledX, scaledY);
    } catch (e) {
      return null;
    }
  }

  bool _isValidPoint(Offset point) {
    return point.dx >= 0 &&
        point.dx <= 1000 &&
        point.dy >= 0 &&
        point.dy <= 2000;
  }

  List<(int, int)> _filterMajorConnections() {
    return connections
        .where(
          (conn) =>
              majorPoints.contains(conn.$1) && majorPoints.contains(conn.$2),
        )
        .toList();
  }

  @override
  bool shouldRepaint(OptimizedSkeletonOverlay oldDelegate) {
    return oldDelegate.poseData != poseData ||
        oldDelegate.opacity != opacity ||
        oldDelegate.enableGlow != enableGlow;
  }
}

/// Animated skeleton overlay with breathing effect
class AnimatedSkeletonOverlay extends StatefulWidget {
  final dynamic poseData;
  final Size frameSize;
  final CameraLensDirection lensDirection;
  final double baseOpacity;

  const AnimatedSkeletonOverlay({
    Key? key,
    required this.poseData,
    required this.frameSize,
    required this.lensDirection,
    this.baseOpacity = 0.35,
  }) : super(key: key);

  @override
  State<AnimatedSkeletonOverlay> createState() =>
      _AnimatedSkeletonOverlayState();
}

class _AnimatedSkeletonOverlayState extends State<AnimatedSkeletonOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _breathController;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _opacityAnimation =
        Tween<double>(
          begin: widget.baseOpacity * 0.8,
          end: widget.baseOpacity * 1.2,
        ).animate(
          CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
        );

    _breathController.repeat();
  }

  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacityAnimation,
      builder: (context, child) {
        return CustomPaint(
          painter: OptimizedSkeletonOverlay(
            poseData: widget.poseData,
            frameSize: widget.frameSize,
            lensDirection: widget.lensDirection,
            opacity: _opacityAnimation.value,
            enableGlow: true,
            enableMajorPointsOnly: false,
          ),
          isComplex: true,
          willChange: true,
        );
      },
    );
  }
}

/// Body center and shoulder center indicator
class BodyCenterIndicator extends CustomPainter {
  final dynamic poseData;
  final Size frameSize;
  final CameraLensDirection lensDirection;

  BodyCenterIndicator({
    required this.poseData,
    required this.frameSize,
    required this.lensDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    try {
      final landmarks = poseData?.landmarks;
      if (landmarks == null || landmarks.length < 12) return;

      // Left shoulder (idx 11), Right shoulder (idx 12)
      final leftShoulder = _getLandmarkPosition(11, size);
      final rightShoulder = _getLandmarkPosition(12, size);

      if (leftShoulder != null && rightShoulder != null) {
        // Shoulder center
        final shoulderCenter = Offset(
          (leftShoulder.dx + rightShoulder.dx) / 2,
          (leftShoulder.dy + rightShoulder.dy) / 2,
        );

        // Draw indicator
        final paint = Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(shoulderCenter, 4, paint);

        // Draw subtle line to center
        final centerPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.2)
          ..strokeWidth = 1;

        canvas.drawLine(
          shoulderCenter,
          Offset(size.width / 2, size.height / 2),
          centerPaint,
        );
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Offset? _getLandmarkPosition(int landmarkIndex, Size size) {
    try {
      final landmarks = poseData?.landmarks;
      if (landmarks == null || landmarks.length <= landmarkIndex) {
        return null;
      }

      final landmark = landmarks[landmarkIndex];
      if (landmark == null) return null;

      double x = landmark.x ?? landmark.position?.dx ?? 0;
      double y = landmark.y ?? landmark.position?.dy ?? 0;

      if (lensDirection == CameraLensDirection.front) {
        x = frameSize.width - x;
      }

      return Offset(
        (x / frameSize.width) * size.width,
        (y / frameSize.height) * size.height,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  bool shouldRepaint(BodyCenterIndicator oldDelegate) {
    return oldDelegate.poseData != poseData;
  }
}
