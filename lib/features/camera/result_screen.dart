import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:snapyo/features/gallery/providers/gallery_provider.dart';
import 'package:snapyo/features/gallery/models/photo_metadata.dart';

class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final galleryAsync = ref.watch(galleryNotifierProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Results',
            style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () {
              // TODO: implement sharing
            },
          ),
        ],
      ),
      body: galleryAsync.when(
        data: (photos) {
          if (photos.isEmpty) {
            return const Center(
              child: Text(
                'No photos captured yet',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          // Show the most recent photos first
          final recentPhotos = photos.reversed.toList();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: recentPhotos.length,
            separatorBuilder: (_, __) => const Divider(height: 24, color: Colors.white24),
            itemBuilder: (context, index) {
              final photo = recentPhotos[index];
              return _ResultPhotoCard(photo: photo);
            },
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white))),
        error: (error, stack) => Center(
          child: Text(
            'Failed to load results: $error',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _ResultPhotoCard extends StatelessWidget {
  final PhotoMetadata photo;

  const _ResultPhotoCard({required this.photo});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo thumbnail
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: photo.filePath.startsWith('http')
                ? Image.network(
                    photo.filePath,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image, size: 40),
                  )
                : Image.file(
                    File(photo.filePath),
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image, size: 40),
                  ),
          ),

          // Photo info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Captured at ${photo.capturedAt.hour}:${photo.capturedAt.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pose Score',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${photo.poseMatchScore?.toStringAsFixed(0) ?? '-'} / 100',
                  style: TextStyle(
                    color: photo.poseMatchScore != null && photo.poseMatchScore! >= 90
                        ? Colors.greenAccent
                        : photo.poseMatchScore != null && photo.poseMatchScore! >= 75
                        ? Colors.amber
                        : Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ResultActionButton(
                      icon: Icons.crop_rotate,
                      label: 'Edit',
                      onPressed: () {
                        // TODO: implement edit
                      },
                    ),
                    _ResultActionButton(
                      icon: Icons.share,
                      label: 'Share',
                      onPressed: () {
                        // TODO: implement share
                      },
                    ),
                    _ResultActionButton(
                      icon: Icons.delete,
                      label: 'Delete',
                      onPressed: () {
                        // TODO: implement delete
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _ResultActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon, color: Colors.white),
          onPressed: onPressed,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}