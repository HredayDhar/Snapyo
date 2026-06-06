class PoseMatch {
  final String poseId;
  final double score;
  final String? worstJoint;
  final double? deviation;

  const PoseMatch({
    required this.poseId,
    required this.score,
    this.worstJoint,
    this.deviation,
  });
}
