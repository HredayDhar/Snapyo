import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/pose_definition.dart';

part 'pose_library_provider.g.dart';

@riverpod
Future<List<PoseDefinition>> poseLibrary(PoseLibraryRef ref) async {
  final manifest = await rootBundle.loadString('assets/poses/portrait.json');
  final json = jsonDecode(manifest) as Map<String, dynamic>;
  if (json['poses'] is! List) {
    return [];
  }
  return (json['poses'] as List)
      .map(
        (dynamic item) => PoseDefinition.fromJson(item as Map<String, dynamic>),
      )
      .toList();
}
