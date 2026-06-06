import 'package:flutter/material.dart';

class TopBar extends StatelessWidget {
  final VoidCallback onToggleGrid;
  final VoidCallback onOpenSettings;

  const TopBar({
    super.key,
    required this.onToggleGrid,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: onToggleGrid,
              icon: const Icon(Icons.grid_3x3),
              color: Colors.white,
            ),
            IconButton(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings),
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}
