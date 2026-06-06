import 'dart:async';

import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/gallery/models/photo_metadata.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError(
    'StorageService must be overridden in ProviderScope',
  );
});

class StorageService {
  final Isar isar;

  StorageService(this.isar);

  static Future<StorageService> openIsar() async {
    final directory = await getApplicationSupportDirectory();
    final isar = await Isar.open(
      [PhotoMetadataSchema],
      directory: directory.path,
      inspector: false,
    );
    return StorageService(isar);
  }

  Future<void> close() async {
    if (!isar.isOpen) {
      return;
    }
    await isar.close(deleteFromDisk: false);
  }

  Future<void> savePhotoMetadata(PhotoMetadata metadata) async {
    await isar.writeTxn(() async {
      await isar.photoMetadatas.put(metadata);
    });
  }
}
