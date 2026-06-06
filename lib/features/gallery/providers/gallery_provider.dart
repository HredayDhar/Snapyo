import 'package:isar/isar.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/photo_metadata.dart';
import '../../../core/services/storage_service.dart';

part 'gallery_provider.g.dart';

@riverpod
class GalleryNotifier extends _$GalleryNotifier {
  @override
  Future<List<PhotoMetadata>> build() async {
    final storage = ref.read(storageServiceProvider);
    return storage.isar.photoMetadatas.where().sortByCapturedAtDesc().findAll();
  }
}
