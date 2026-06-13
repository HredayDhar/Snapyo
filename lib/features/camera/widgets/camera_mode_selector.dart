/// iPhone-style camera mode selector with smooth transitions.

import 'package:flutter/material.dart';

enum CameraMode { auto, portrait, pro, aiCoach }

class CameraModeSelector extends StatefulWidget {
  final CameraMode selectedMode;
  final ValueChanged<CameraMode> onModeChanged;

  const CameraModeSelector({
    Key? key,
    required this.selectedMode,
    required this.onModeChanged,
  }) : super(key: key);

  @override
  State<CameraModeSelector> createState() => _CameraModeSelectorState();
}

class _CameraModeSelectorState extends State<CameraModeSelector>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: widget.selectedMode.index,
      viewportFraction: 0.25,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      color: Colors.transparent,
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.horizontal,
        onPageChanged: (index) {
          widget.onModeChanged(CameraMode.values[index]);
        },
        itemCount: CameraMode.values.length,
        itemBuilder: (context, index) {
          final mode = CameraMode.values[index];
          final isSelected = widget.selectedMode == mode;

          return Center(
            child: GestureDetector(
              onTap: () {
                widget.onModeChanged(mode);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              child: _ModePill(
                label: _getModeLabel(mode),
                isSelected: isSelected,
              ),
            ),
          );
        },
      ),
    );
  }

  String _getModeLabel(CameraMode mode) {
    switch (mode) {
      case CameraMode.auto:
        return 'Auto';
      case CameraMode.portrait:
        return 'Portrait';
      case CameraMode.pro:
        return 'Pro';
      case CameraMode.aiCoach:
        return 'AI Coach';
    }
  }
}

class _ModePill extends StatefulWidget {
  final String label;
  final bool isSelected;

  const _ModePill({
    required this.label,
    required this.isSelected,
  });

  @override
  State<_ModePill> createState() => _ModePillState();
}

class _ModePillState extends State<_ModePill> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _colorAnimation = ColorTween(
      begin: Colors.white.withValues(alpha: 0.5),
      end: Colors.white,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    if (widget.isSelected) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(_ModePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSelected != widget.isSelected) {
      if (widget.isSelected) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? Colors.white.withValues(alpha: 0.2)
                  : Colors.transparent,
              border: Border.all(
                color: _colorAnimation.value ?? Colors.white,
                width: widget.isSelected ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.label,
              style: TextStyle(
                color: _colorAnimation.value,
                fontSize: 13,
                fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          );
        );
      },
    );
  }
}

/// Simplified mode selector for top UI
class CompactModeIndicator extends StatelessWidget {
  final CameraMode mode;
  final VoidCallback? onTap;

  const CompactModeIndicator({
    Key? key,
    required this.mode,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Text(
          _getModeLabel(mode),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  String _getModeLabel(CameraMode mode) {
    switch (mode) {
      case CameraMode.auto:
        return 'Auto';
      case CameraMode.portrait:
        return 'Portrait';
      case CameraMode.pro:
        return 'Pro';
      case CameraMode.aiCoach:
        return 'AI Coach';
    }
  }
}
