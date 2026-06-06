import 'dart:async';
import 'package:camera/camera.dart';
import 'package:gal/gal.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/storage_service.dart';
import '../../../features/gallery/models/photo_metadata.dart';

part 'capture_provider.g.dart';

@riverpod
class CaptureProvider extends _$CaptureProvider {
  @override
  FutureOr<void> build() {
    return null;
  }

  Future<void> capture(CameraController controller) async {
    final picture = await controller.takePicture();
    final savedPath = await _saveToGallery(picture.path);

    final metadata = PhotoMetadata()
      ..filePath = savedPath
      ..capturedAt = DateTime.now();

    await ref.read(storageServiceProvider).savePhotoMetadata(metadata);
  }

  Future<String> _saveToGallery(String path) async {
    await Gal.putImage(path);
    return path;
  }
}
