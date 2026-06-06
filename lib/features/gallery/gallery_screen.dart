import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/gallery_provider.dart';

class GalleryScreen extends ConsumerWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final galleryAsync = ref.watch(galleryNotifierProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Gallery')),
      body: galleryAsync.when(
        data: (photos) {
          if (photos.isEmpty) {
            return const Center(child: Text('No photos yet'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: photos.length,
            separatorBuilder: (_, __) => const Divider(height: 16),
            itemBuilder: (context, index) {
              final photo = photos[index];
              return ListTile(
                title: Text(photo.filePath),
                subtitle: Text(photo.capturedAt.toLocal().toString()),
                trailing: Text(photo.poseMatchScore?.toStringAsFixed(0) ?? '-'),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('Failed to load gallery: $error')),
      ),
    );
  }
}
