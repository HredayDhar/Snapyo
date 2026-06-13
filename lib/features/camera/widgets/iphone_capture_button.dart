/// iPhone-style circular capture button with smooth animations and ripple effect.

import 'package:flutter/material.dart';

class IphoneCaptureButton extends StatefulWidget {
  final VoidCallback onCapture;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;
  final bool isRecording;

  const IphoneCaptureButton({
    Key? key,
    required this.onCapture,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.isRecording = false,
  }) : super(key: key);

  @override
  State<IphoneCaptureButton> createState() => _IphoneCaptureButtonState();
}

class _IphoneCaptureButtonState extends State<IphoneCaptureButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _ringAnimation;

  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _ringAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _isPressed = true;
    _animationController.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _isPressed = false;
    _animationController.reverse();
    widget.onCapture();
  }

  void _onTapCancel() {
    _isPressed = false;
    _animationController.reverse();
  }

  void _onLongPressStart(LongPressStartDetails details) {
    widget.onLongPressStart?.call();
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    _animationController.reverse();
    widget.onLongPressEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onLongPressStart: _onLongPressStart,
      onLongPressEnd: _onLongPressEnd,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ripple/Glow effect
            if (widget.isRecording || _isPressed)
              _RippleEffect(animation: _ringAnimation),

            // Outer ring
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 3,
                ),
              ),
            ),

            // Inner capture area
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.95),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: widget.isRecording
                  ? Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFF3B30),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _RippleEffect extends StatelessWidget {
  final Animation<double> animation;

  const _RippleEffect({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          width: 72 + (animation.value * 20),
          height: 72 + (animation.value * 20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(
                alpha: 0.3 * (1 - animation.value),
              ),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

/// Gallery preview thumbnail widget
class GalleryPreviewButton extends StatelessWidget {
  final VoidCallback onTap;
  final ImageProvider? thumbImage;
  final String? heroTag;

  const GalleryPreviewButton({
    Key? key,
    required this.onTap,
    this.thumbImage,
    this.heroTag,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: thumbImage != null
              ? Image(image: thumbImage!, fit: BoxFit.cover)
              : Center(
                  child: Icon(
                    Icons.photo,
                    color: Colors.white.withValues(alpha: 0.6),
                    size: 24,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Camera flip button (switch front/back camera)
class CameraFlipButton extends StatefulWidget {
  final VoidCallback onFlip;

  const CameraFlipButton({Key? key, required this.onFlip}) : super(key: key);

  @override
  State<CameraFlipButton> createState() => _CameraFlipButtonState();
}

class _CameraFlipButtonState extends State<CameraFlipButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTap() {
    _controller.forward(from: 0);
    widget.onFlip();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: Tween<double>(
        begin: 0,
        end: 1,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: GestureDetector(
        onTap: _onTap,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.3),
          ),
          child: Icon(
            Icons.flip_camera_ios,
            color: Colors.white.withValues(alpha: 0.8),
            size: 24,
          ),
        ),
      ),
    );
  }
}

/// Flash mode button (placeholder for future)
class FlashButton extends StatefulWidget {
  final ValueChanged<FlashMode> onModeChanged;
  final FlashMode initialMode;

  const FlashButton({
    Key? key,
    required this.onModeChanged,
    this.initialMode = FlashMode.auto,
  }) : super(key: key);

  @override
  State<FlashButton> createState() => _FlashButtonState();
}

enum FlashMode { off, on, auto }

class _FlashButtonState extends State<FlashButton> {
  late FlashMode _currentMode;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
  }

  void _toggleFlash() {
    final modes = [FlashMode.off, FlashMode.on, FlashMode.auto];
    final currentIndex = modes.indexOf(_currentMode);
    final nextIndex = (currentIndex + 1) % modes.length;
    _currentMode = modes[nextIndex];
    widget.onModeChanged(_currentMode);
    setState(() {});
  }

  IconData _getIcon() {
    switch (_currentMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.on:
        return Icons.flash_on;
      case FlashMode.auto:
        return Icons.flash_auto;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleFlash,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.3),
        ),
        child: Icon(
          _getIcon(),
          color: Colors.white.withValues(alpha: 0.8),
          size: 24,
        ),
      ),
    );
  }
}
