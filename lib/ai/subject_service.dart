import 'package:snapyo/ai/face_service.dart';
import 'package:snapyo/ai/mediapipe_service.dart';

enum SubjectGroupType { none, single, group, crowd }

class SubjectAnalysis {
  final int peopleCount;
  final SubjectGroupType groupType;

  const SubjectAnalysis({required this.peopleCount, required this.groupType});

  factory SubjectAnalysis.empty() {
    return const SubjectAnalysis(
      peopleCount: 0,
      groupType: SubjectGroupType.none,
    );
  }

  Map<String, Object?> toJson() {
    return {'peopleCount': peopleCount, 'groupType': groupType.name};
  }
}

class SubjectService {
  const SubjectService._();

  static SubjectAnalysis analyze({
    required MediaPipePoseResult? pose,
    required FaceAnalysisResult? face,
  }) {
    final faceCount = face?.faces.length ?? 0;
    final poseCount = pose?.hasPose == true ? 1 : 0;
    final peopleCount = faceCount > 0 ? faceCount : poseCount;

    return SubjectAnalysis(
      peopleCount: peopleCount,
      groupType: _groupType(peopleCount),
    );
  }

  static SubjectGroupType _groupType(int count) {
    if (count <= 0) return SubjectGroupType.none;
    if (count == 1) return SubjectGroupType.single;
    if (count <= 4) return SubjectGroupType.group;
    return SubjectGroupType.crowd;
  }
}
