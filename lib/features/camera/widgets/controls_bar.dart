import 'package:flutter/material.dart';

class ControlsBar extends StatelessWidget {
  final VoidCallback onOpenGallery;
  final Widget captureButton;

  const ControlsBar({
    super.key,
    required this.onOpenGallery,
    required this.captureButton,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: onOpenGallery,
              icon: const Icon(Icons.photo_library),
              color: Colors.white,
            ),
            captureButton,
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}
