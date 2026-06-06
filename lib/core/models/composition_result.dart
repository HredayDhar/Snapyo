import 'dart:ui';

enum MoveDirection { up, down, left, right, none }

class CompositionResult {
  final bool isOnThird;
  final bool isOnGoldenRatio;
  final double headroomRatio;
  final MoveDirection moveDirection;
  final Offset? targetPoint;

  const CompositionResult({
    required this.isOnThird,
    required this.isOnGoldenRatio,
    required this.headroomRatio,
    required this.moveDirection,
    this.targetPoint,
  });

  factory CompositionResult.empty() {
    return const CompositionResult(
      isOnThird: false,
      isOnGoldenRatio: false,
      headroomRatio: 0,
      moveDirection: MoveDirection.none,
      targetPoint: null,
    );
  }
}
