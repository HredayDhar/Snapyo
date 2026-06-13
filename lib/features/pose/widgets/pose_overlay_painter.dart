import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:snapyo/ai/camera_coach.dart';
import 'package:snapyo/ai/mediapipe_service.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

class PoseOverlayPainter extends CustomPainter {
  final AiFrameAnalysis? analysis;
  final CameraLensDirection lensDirection;

  PoseOverlayPainter({required this.analysis, required this.lensDirection});

  static const _connections = [
    (PoseLandmarkKind.leftEyeInner, PoseLandmarkKind.leftEye),
    (PoseLandmarkKind.leftEye, PoseLandmarkKind.leftEyeOuter),
    (PoseLandmarkKind.rightEyeInner, PoseLandmarkKind.rightEye),
    (PoseLandmarkKind.rightEye, PoseLandmarkKind.rightEyeOuter),
    (PoseLandmarkKind.leftShoulder, PoseLandmarkKind.rightShoulder),
    (PoseLandmarkKind.leftShoulder, PoseLandmarkKind.leftElbow),
    (PoseLandmarkKind.leftElbow, PoseLandmarkKind.leftWrist),
    (PoseLandmarkKind.leftWrist, PoseLandmarkKind.leftThumb),
    (PoseLandmarkKind.leftWrist, PoseLandmarkKind.leftIndex),
    (PoseLandmarkKind.leftWrist, PoseLandmarkKind.leftPinky),
    (PoseLandmarkKind.rightShoulder, PoseLandmarkKind.rightElbow),
    (PoseLandmarkKind.rightElbow, PoseLandmarkKind.rightWrist),
    (PoseLandmarkKind.rightWrist, PoseLandmarkKind.rightThumb),
    (PoseLandmarkKind.rightWrist, PoseLandmarkKind.rightIndex),
    (PoseLandmarkKind.rightWrist, PoseLandmarkKind.rightPinky),
    (PoseLandmarkKind.leftShoulder, PoseLandmarkKind.leftHip),
    (PoseLandmarkKind.rightShoulder, PoseLandmarkKind.rightHip),
    (PoseLandmarkKind.leftHip, PoseLandmarkKind.rightHip),
    (PoseLandmarkKind.leftHip, PoseLandmarkKind.leftKnee),
    (PoseLandmarkKind.leftKnee, PoseLandmarkKind.leftAnkle),
    (PoseLandmarkKind.leftAnkle, PoseLandmarkKind.leftHeel),
    (PoseLandmarkKind.leftHeel, PoseLandmarkKind.leftFootIndex),
    (PoseLandmarkKind.rightHip, PoseLandmarkKind.rightKnee),
    (PoseLandmarkKind.rightKnee, PoseLandmarkKind.rightAnkle),
    (PoseLandmarkKind.rightAnkle, PoseLandmarkKind.rightHeel),
    (PoseLandmarkKind.rightHeel, PoseLandmarkKind.rightFootIndex),
    (PoseLandmarkKind.nose, PoseLandmarkKind.leftEye),
    (PoseLandmarkKind.nose, PoseLandmarkKind.rightEye),
    (PoseLandmarkKind.leftEye, PoseLandmarkKind.leftEar),
    (PoseLandmarkKind.rightEye, PoseLandmarkKind.rightEar),
    (PoseLandmarkKind.mouthLeft, PoseLandmarkKind.mouthRight),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final currentAnalysis = analysis;
    if (currentAnalysis == null) {
      return;
    }

    _drawFaces(canvas, size, currentAnalysis);
    _drawPose(canvas, size, currentAnalysis);
    _drawGuides(canvas, size, currentAnalysis);
    _drawScore(canvas, currentAnalysis);
  }

  void _drawPose(Canvas canvas, Size size, AiFrameAnalysis currentAnalysis) {
    final currentPose = currentAnalysis.pose;
    if (currentPose == null) {
      return;
    }
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    final pointPaint = Paint()
      ..color = Colors.lightBlueAccent
      ..style = PaintingStyle.fill;
    final haloPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    for (final (fromType, toType) in _connections) {
      final from = currentPose.getLandmark(fromType);
      final to = currentPose.getLandmark(toType);
      if (!_isReliable(from) || !_isReliable(to)) continue;
      canvas.drawLine(
        _mapPoint(from!, currentAnalysis.frameSize, size),
        _mapPoint(to!, currentAnalysis.frameSize, size),
        linePaint,
      );
    }

    for (final type in PoseLandmarkKind.values) {
      final landmark = currentPose.getLandmark(type);
      if (!_isReliable(landmark)) continue;
      final point = _mapPoint(landmark!, currentAnalysis.frameSize, size);
      canvas.drawCircle(point, 6, haloPaint);
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  void _drawGuides(Canvas canvas, Size size, AiFrameAnalysis currentAnalysis) {
    final guidePaint = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    _drawRuleOfThirds(canvas, size, framePaint);

    for (final guide in currentAnalysis.coach.visualGuides) {
      if (guide.type == CoachGuideType.framing && guide.targetRect != null) {
        final rect = _mapRect(
          guide.targetRect!,
          currentAnalysis.frameSize,
          size,
        ).inflate(12);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          framePaint,
        );
      }

      if (guide.type == CoachGuideType.levelShoulders) {
        _drawShoulderLevel(canvas, size, currentAnalysis, guidePaint);
        continue;
      }
      if (guide.type == CoachGuideType.levelHead) {
        _drawHeadLevel(canvas, size, currentAnalysis, guidePaint);
        continue;
      }

      final anchor = _guideAnchor(guide, currentAnalysis, size);
      if (anchor == null) continue;
      final direction = _arrowDirection(guide.type);
      if (direction == null) continue;
      _drawArrow(canvas, anchor, direction, guidePaint);
    }
  }

  void _drawRuleOfThirds(Canvas canvas, Size size, Paint paint) {
    final thirdW = size.width / 3;
    final thirdH = size.height / 3;
    for (var index = 1; index < 3; index += 1) {
      canvas.drawLine(
        Offset(thirdW * index, 0),
        Offset(thirdW * index, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, thirdH * index),
        Offset(size.width, thirdH * index),
        paint,
      );
    }
  }

  void _drawHeadLevel(
    Canvas canvas,
    Size size,
    AiFrameAnalysis currentAnalysis,
    Paint paint,
  ) {
    final pose = currentAnalysis.pose;
    final left = pose?.leftEye;
    final right = pose?.rightEye;
    if (!_isReliable(left) || !_isReliable(right)) return;
    final leftPoint = _mapPoint(left!, currentAnalysis.frameSize, size);
    final rightPoint = _mapPoint(right!, currentAnalysis.frameSize, size);
    final centerY = (leftPoint.dy + rightPoint.dy) / 2;
    final centerX = (leftPoint.dx + rightPoint.dx) / 2;
    final halfWidth = max((leftPoint.dx - rightPoint.dx).abs(), 42.0);
    canvas.drawLine(
      Offset(centerX - halfWidth, centerY),
      Offset(centerX + halfWidth, centerY),
      paint,
    );
  }

  void _drawShoulderLevel(
    Canvas canvas,
    Size size,
    AiFrameAnalysis currentAnalysis,
    Paint paint,
  ) {
    final pose = currentAnalysis.pose;
    final left = pose?.leftShoulder;
    final right = pose?.rightShoulder;
    if (!_isReliable(left) || !_isReliable(right)) return;
    final leftPoint = _mapPoint(left!, currentAnalysis.frameSize, size);
    final rightPoint = _mapPoint(right!, currentAnalysis.frameSize, size);
    final centerY = (leftPoint.dy + rightPoint.dy) / 2;
    final start = Offset(min(leftPoint.dx, rightPoint.dx) - 24, centerY);
    final end = Offset(max(leftPoint.dx, rightPoint.dx) + 24, centerY);
    canvas.drawLine(start, end, paint);
  }

  Offset? _guideAnchor(
    CoachVisualGuide guide,
    AiFrameAnalysis currentAnalysis,
    Size size,
  ) {
    if (guide.targetPoint != null) {
      final mapped = _mapOffset(
        guide.targetPoint!,
        currentAnalysis.frameSize,
        size,
      );
      if (guide.type == CoachGuideType.headUp) {
        return mapped.translate(0, -54);
      }
      if (guide.type == CoachGuideType.headDown) {
        return mapped.translate(0, -24);
      }
      return mapped;
    }
    if (guide.targetRect != null) {
      return _mapRect(
        guide.targetRect!,
        currentAnalysis.frameSize,
        size,
      ).center;
    }
    return null;
  }

  Offset? _arrowDirection(CoachGuideType type) {
    switch (type) {
      case CoachGuideType.moveLeft:
      case CoachGuideType.rotateLeft:
        return const Offset(-1, 0);
      case CoachGuideType.moveRight:
      case CoachGuideType.rotateRight:
        return const Offset(1, 0);
      case CoachGuideType.moveUp:
      case CoachGuideType.headUp:
        return const Offset(0, -1);
      case CoachGuideType.moveDown:
      case CoachGuideType.headDown:
        return const Offset(0, 1);
      case CoachGuideType.levelHead:
      case CoachGuideType.levelShoulders:
      case CoachGuideType.framing:
        return null;
    }
  }

  void _drawArrow(Canvas canvas, Offset anchor, Offset direction, Paint paint) {
    final unit = direction.distance == 0
        ? const Offset(0, -1)
        : direction / direction.distance;
    final start = anchor - unit * 34;
    final end = anchor + unit * 34;
    final normal = Offset(-unit.dy, unit.dx);
    canvas.drawLine(start, end, paint);
    canvas.drawLine(end, end - unit * 18 + normal * 11, paint);
    canvas.drawLine(end, end - unit * 18 - normal * 11, paint);
  }

  void _drawFaces(Canvas canvas, Size size, AiFrameAnalysis currentAnalysis) {
    final facePaint = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final face in currentAnalysis.face?.faces ?? const []) {
      final rect = _mapRect(face.boundingBox, currentAnalysis.frameSize, size);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        facePaint,
      );
    }
  }

  void _drawScore(Canvas canvas, AiFrameAnalysis currentAnalysis) {
    final label = 'Pose Score: ${currentAnalysis.score.score}/100';
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = Rect.fromLTWH(16, 58, max(48, painter.width + 24), 34);
    final background = Paint()..color = Colors.black.withValues(alpha: 0.65);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      background,
    );
    painter.paint(
      canvas,
      Offset(rect.left + (rect.width - painter.width) / 2, rect.top + 6),
    );
  }

  Offset _mapPoint(PoseLandmarkData landmark, Size imageSize, Size canvasSize) {
    return _mapOffset(
      Offset(landmark.x * imageSize.width, landmark.y * imageSize.height),
      imageSize,
      canvasSize,
    );
  }

  Rect _mapRect(Rect rect, Size imageSize, Size canvasSize) {
    final topLeft = _mapOffset(rect.topLeft, imageSize, canvasSize);
    final bottomRight = _mapOffset(rect.bottomRight, imageSize, canvasSize);
    return Rect.fromLTRB(
      min(topLeft.dx, bottomRight.dx),
      min(topLeft.dy, bottomRight.dy),
      max(topLeft.dx, bottomRight.dx),
      max(topLeft.dy, bottomRight.dy),
    );
  }

  Offset _mapOffset(Offset point, Size imageSize, Size canvasSize) {
    if (imageSize.isEmpty || canvasSize.isEmpty) return Offset.zero;

    final scale = max(
      canvasSize.width / imageSize.width,
      canvasSize.height / imageSize.height,
    );
    final fittedWidth = imageSize.width * scale;
    final fittedHeight = imageSize.height * scale;
    final dx = (canvasSize.width - fittedWidth) / 2;
    final dy = (canvasSize.height - fittedHeight) / 2;

    var x = point.dx * scale + dx;
    final y = point.dy * scale + dy;
    if (lensDirection == CameraLensDirection.front) {
      x = canvasSize.width - x;
    }
    return Offset(x, y);
  }

  bool _isReliable(PoseLandmarkData? landmark) {
    return landmark != null && landmark.visibility > 0.45;
  }

  @override
  bool shouldRepaint(covariant PoseOverlayPainter oldDelegate) {
    return oldDelegate.analysis != analysis ||
        oldDelegate.lensDirection != lensDirection;
  }
}

class OverlayPainter extends PoseOverlayPainter {
  OverlayPainter({required super.analysis, required super.lensDirection});
}
