import 'package:camera/camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'camera_provider.dart';

part 'camera_frame_provider.g.dart';

@riverpod
Stream<CameraImage> cameraFrame(CameraFrameRef ref) {
  final cameraAsync = ref.watch(cameraProviderProvider);
  if (!cameraAsync.hasValue) {
    return const Stream.empty();
  }

  final notifier = ref.read(cameraProviderProvider.notifier);
  return notifier.cameraStream;
}
