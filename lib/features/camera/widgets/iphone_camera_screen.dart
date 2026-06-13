/// iPhone-style Camera Screen - Redesigned UI with minimal, clean aesthetic.

import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Import your existing providers
import 'providers/ai_analysis_provider.dart';
import 'providers/camera_provider.dart';
import 'providers/capture_provider.dart';

// Import new UI components
import 'widgets/iphone_capture_button.dart';
import 'widgets/score_ring_indicator.dart';
import 'widgets/camera_mode_selector.dart';
import 'widgets/ai_overlay_components.dart';
import 'widgets/optimized_skeleton_overlay.dart';

class IphoneCameraScreen extends ConsumerStatefulWidget {
  const IphoneCameraScreen({super.key});

  @override
  ConsumerState<IphoneCameraScreen> createState() => _IphoneCameraScreenState();
}

class _IphoneCameraScreenState extends ConsumerState<IphoneCameraScreen>
    with WidgetsBindingObserver {
  // UI state
  CameraMode _selectedMode = CameraMode.auto;
  Offset? _focusPoint;
  FlashMode _flashMode = FlashMode.auto;
  bool _showGrid = false;

  // Timers
  Timer? _focusTimeout;
  Timer? _statusTimeout;

  String? _autoCaptureStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusTimeout?.cancel();
    _statusTimeout?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cameraProvider = ref.read(cameraProviderProvider).valueOrNull;
    if (cameraProvider == null) return;

    if (state == AppLifecycleState.paused) {
      cameraProvider.dispose();
    } else if (state == AppLifecycleState.resumed) {
      ref.refresh(cameraProviderProvider);
    }
  }

  void _handleTapToFocus(TapDownDetails details) {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final localPosition = details.localPosition;
    final tapPosition = renderBox.globalToLocal(localPosition);

    setState(() {
      _focusPoint = tapPosition;
    });

    // Auto-hide focus indicator after animation completes
    _focusTimeout?.cancel();
    _focusTimeout = Timer(const Duration(milliseconds: 600), () {
      setState(() {
        _focusPoint = null;
      });
    });
  }

  void _handleCapture() async {
    final cameraProvider = ref.read(cameraProviderProvider).valueOrNull;
    if (cameraProvider == null) return;

    try {
      final image = await cameraProvider.takePicture();

      // Show capture feedback
      setState(() {
        _autoCaptureStatus = 'Captured!';
      });

      _statusTimeout?.cancel();
      _statusTimeout = Timer(const Duration(seconds: 1), () {
        setState(() {
          _autoCaptureStatus = null;
        });
      });

      // Navigate to gallery or editor
      if (mounted) {
        // context.push('/editor', extra: image);
      }
    } catch (e) {
      debugPrint('Capture error: $e');
    }
  }

  void _handleCameraFlip() {
    // Implement camera flip logic
  }

  void _toggleGridOverlay() {
    setState(() {
      _showGrid = !_showGrid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cameraAsync = ref.watch(cameraProviderProvider);
    final aiAnalysis = ref.watch(aiAnalysisProvider).valueOrNull;

    return Scaffold(
      backgroundColor: Colors.black,
      body: cameraAsync.when(
        data: (controller) {
          if (!controller.value.isInitialized) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }

          return _buildCameraUI(controller: controller, aiAnalysis: aiAnalysis);
        },
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
        error: (error, stack) => Center(
          child: Text(
            'Camera Error: $error',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraUI({
    required CameraController controller,
    required dynamic aiAnalysis,
  }) {
    return GestureDetector(
      onTapDown: _handleTapToFocus,
      child: Stack(
        children: [
          // Camera preview
          Positioned.fill(child: CameraPreview(controller)),

          // ========== OVERLAY LAYERS ==========

          // 1. Skeleton overlay (very subtle, low opacity)
          if (aiAnalysis != null)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedSkeletonOverlay(
                  poseData: aiAnalysis.pose,
                  frameSize: aiAnalysis.frameSize,
                  lensDirection: controller.description.lensDirection,
                  baseOpacity: 0.3,
                ),
              ),
            ),

          // 2. Grid overlay (rule of thirds)
          if (_showGrid)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: RuleOfThirdsGrid(visible: true, opacity: 0.15),
                ),
              ),
            ),

          // 3. Focus guide (corner markers)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: CornerFocusGuides(visible: true, opacity: 0.2),
              ),
            ),
          ),

          // 4. Face center indicator
          if (aiAnalysis?.pose != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: FaceCenterIndicator(
                    poseStable: aiAnalysis?.coach?.poseStable ?? false,
                    opacity: 0.5,
                  ),
                ),
              ),
            ),

          // 5. Tap-to-focus animation
          if (_focusPoint != null)
            FocusIndicatorOverlay(
              focusPoint: _focusPoint,
              animationDuration: const Duration(milliseconds: 400),
            ),

          // ========== TOP UI ==========

          // Top bar with mode and flash
          SafeArea(
            child: Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Mode indicator
                    CompactModeIndicator(
                      mode: _selectedMode,
                      onTap: () {
                        _showModeSelector(context);
                      },
                    ),

                    // Flash button
                    FlashButton(
                      initialMode: _flashMode,
                      onModeChanged: (mode) {
                        setState(() {
                          _flashMode = mode;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Score ring (top-right corner)
          if (aiAnalysis != null)
            Positioned(
              top: 50,
              right: 16,
              child: ScoreRingIndicator(
                score: aiAnalysis.score?.score ?? 0,
                showLabel: true,
              ),
            ),

          // ========== AI SUGGESTION BUBBLE ==========

          // Suggestion (top-center, above camera)
          if (aiAnalysis != null)
            Positioned(
              top: 120,
              left: 0,
              right: 0,
              child: Center(
                child: AiSuggestionBubble(
                  suggestion: aiAnalysis.decision?.issues.isNotEmpty ?? false
                      ? aiAnalysis.decision.issues.first.suggestion
                      : null,
                  secondaryHints: (aiAnalysis.decision?.issues ?? [])
                      .skip(1)
                      .take(2)
                      .map((issue) => issue.suggestion)
                      .toList(),
                  fadeDuration: const Duration(milliseconds: 300),
                ),
              ),
            ),

          // ========== BOTTOM UI ==========
          SafeArea(
            child: Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Capture status badge
                    if (_autoCaptureStatus != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            _autoCaptureStatus!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                    // Camera controls row
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Gallery preview
                          GalleryPreviewButton(
                            onTap: () {
                              // Navigate to gallery
                            },
                            thumbImage: null,
                          ),

                          // Capture button (center)
                          IphoneCaptureButton(
                            onCapture: _handleCapture,
                            isRecording: false,
                          ),

                          // Camera flip button
                          CameraFlipButton(onFlip: _handleCameraFlip),
                        ],
                      ),
                    ),

                    // Bottom settings row
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: _toggleGridOverlay,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _showGrid
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _showGrid ? 'Grid ON' : 'Grid OFF',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showModeSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black.withValues(alpha: 0.9),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Camera Mode',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  _modeOption(CameraMode.auto, context),
                  _modeOption(CameraMode.portrait, context),
                  _modeOption(CameraMode.pro, context),
                  _modeOption(CameraMode.aiCoach, context),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeOption(CameraMode mode, BuildContext context) {
    final isSelected = _selectedMode == mode;
    final label = mode == CameraMode.auto
        ? 'Auto'
        : mode == CameraMode.portrait
        ? 'Portrait'
        : mode == CameraMode.pro
        ? 'Pro'
        : 'AI Coach';

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMode = mode;
        });
        Navigator.pop(context);
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.2),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
