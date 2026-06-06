import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers/camera_provider.dart';
import 'providers/camera_settings_provider.dart';
import 'providers/capture_provider.dart';
import 'widgets/capture_button.dart';
import 'widgets/controls_bar.dart';
import 'widgets/top_bar.dart';
import 'widgets/viewfinder.dart';

class CameraScreen extends ConsumerWidget {
  const CameraScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cameraAsync = ref.watch(cameraProviderProvider);
    final showGrid = ref.watch(gridOverlayProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: cameraAsync.when(
        data: (controller) {
          if (!controller.value.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          return Stack(
            children: [
              Positioned.fill(child: Viewfinder(controller: controller)),
              if (showGrid)
                Positioned.fill(child: CustomPaint(painter: _GridPainter())),
              Positioned.fill(
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TopBar(
                        onToggleGrid: () =>
                            ref.read(gridOverlayProvider.notifier).toggle(),
                        onOpenSettings: () {
                          // TODO: add settings panel
                        },
                      ),
                      const Spacer(),
                      ControlsBar(
                        onOpenGallery: () => context.push('/gallery'),
                        captureButton: CaptureButton(
                          onPressed: () async {
                            await ref
                                .read(captureProviderProvider.notifier)
                                .capture(controller);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text(
            'Camera failed: $error',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final thirdW = size.width / 3;
    final thirdH = size.height / 3;
    for (var index = 1; index < 3; index += 1) {
      canvas.drawLine(
        Offset(thirdW * index, 0),
        Offset(thirdW * index, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, thirdH * index),
        Offset(size.width, thirdH * index),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
