import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:snapyo/ai/auto_capture_manager.dart';
import 'package:snapyo/ai/coach_mode.dart';
import 'package:snapyo/ai/suggestion_engine.dart';

import '../pose/widgets/pose_overlay_painter.dart';
import 'providers/ai_analysis_provider.dart';
import 'providers/camera_provider.dart';
import 'providers/camera_settings_provider.dart';
import 'providers/capture_provider.dart';
import 'providers/camera_ux_provider.dart';
import 'widgets/capture_button.dart';
import 'widgets/controls_bar.dart';
import 'widgets/top_bar.dart';
import 'widgets/viewfinder.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  final AutoCaptureManager _autoCaptureManager = AutoCaptureManager();

  String? _autoCaptureStatus;
  Timer? _autoCaptureStatusTimer;

  @override
  void dispose() {
    _autoCaptureStatusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraAsync = ref.watch(cameraProviderProvider);
    final showGrid = ref.watch(gridOverlayProvider);
    final coachMode = ref.watch(coachModeProvider);
    final aiAnalysis = ref.watch(aiAnalysisProvider).valueOrNull;
    final cameraUxState = ref.watch(cameraUXControllerProvider.select((controller) => controller.state));

    ref.listen(aiAnalysisProvider, (previous, next) {
      final analysis = next.valueOrNull;
      if (analysis == null) return;
      final controller = ref.read(cameraProviderProvider).valueOrNull;
      if (controller == null) return;
      unawaited(_maybeAutoCapture(controller, analysis));
    });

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
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: PoseOverlayPainter(
                      analysis: aiAnalysis,
                      lensDirection: controller.description.lensDirection,
                    ),
                  ),
                ),
              ),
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
                      _CoachModeSelector(
                        value: coachMode,
                        onChanged: (mode) {
                          ref.read(coachModeProvider.notifier).state = mode;
                        },
                      ),
                      if (_autoCaptureStatus != null)
                        _AutoCaptureStatusBadge(status: _autoCaptureStatus!),
                      const Spacer(),
                      _LiveGuidancePanel(
                        state: cameraUxState,
                      ),
                      ControlsBar(
                        onOpenGallery: () => context.push('/gallery'),
                        captureButton: CaptureButton(
                          onPressed: () async {
                            await ref
                                .read(captureProviderProvider.notifier)
                                .captureBurst(controller);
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

  Future<void> _maybeAutoCapture(
    CameraController controller,
    AiFrameAnalysis analysis,
  ) async {
    await _autoCaptureManager.evaluateAndCapture(
      analysis: analysis,
      controller: controller,
      capture: (controller) =>
          ref.read(captureProviderProvider.notifier).capture(controller),
      onEvent: (event) {
        _setAutoCaptureStatus(event.message);
        if (event.state == AutoCaptureUiState.capturing ||
            event.state == AutoCaptureUiState.captureFailed) {
          _scheduleAutoCaptureStatusClear();
        }
      },
    );
  }

  void _setAutoCaptureStatus(String status) {
    _autoCaptureStatusTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _autoCaptureStatus = status;
    });
  }

  void _scheduleAutoCaptureStatusClear() {
    _autoCaptureStatusTimer?.cancel();
    _autoCaptureStatusTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _autoCaptureStatus = null;
      });
    });
  }
}

class _CoachModeSelector extends StatelessWidget {
  final CoachMode value;
  final ValueChanged<CoachMode> onChanged;

  const _CoachModeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SegmentedButton<CoachMode>(
        segments: CoachMode.values
            .map(
              (mode) => ButtonSegment<CoachMode>(
                value: mode,
                label: Text(mode.label),
              ),
            )
            .toList(growable: false),
        selected: {value},
        showSelectedIcon: false,
        onSelectionChanged: (selected) => onChanged(selected.first),
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white.withValues(alpha: 0.22);
            }
            return Colors.black.withValues(alpha: 0.35);
          }),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          side: const WidgetStatePropertyAll(BorderSide(color: Colors.white24)),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 8),
          ),
        ),
      ),
    );
  }
}

class _AiSuggestionPanel extends StatelessWidget {
  final List<String> suggestions;
  final int? score;
  final String? scene;
  final String? subjectGroup;

  const _AiSuggestionPanel({
    required this.suggestions,
    required this.score,
    required this.scene,
    required this.subjectGroup,
  });

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty && score == null) {
      return const SizedBox.shrink();
    }

    final visibleSuggestions = suggestions.isEmpty
        ? const ['Hold steady']
        : suggestions.take(3).toList(growable: false);
    final contextLabel = [
      if (scene != null) scene,
      if (subjectGroup != null && subjectGroup != 'none') subjectGroup,
    ].join(' / ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (score != null) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: SizedBox(
                    width: 76,
                    height: 52,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Pose Score',
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$score/100',
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (contextLabel.isNotEmpty) ...[
                      Text(
                        contextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    for (final suggestion in visibleSuggestions) ...[
                      Text(
                        suggestion,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (suggestion != visibleSuggestions.last)
                        const SizedBox(height: 3),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoCaptureStatusBadge extends StatelessWidget {
  final String status;

  const _AutoCaptureStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.greenAccent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.greenAccent.withValues(alpha: 0.7),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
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

class _LiveGuidancePanel extends StatelessWidget {
  final CameraUXState state;

  const _LiveGuidancePanel({required this.state});

  @override
  Widget build(BuildContext context) {
    if (!state.hasSuggestions && state.displayScore == 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Score display
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white12),
                ),
                child: SizedBox(
                  width: 76,
                  height: 52,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Pose Score',
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${state.displayScore}/100',
                        maxLines: 1,
                        style: TextStyle(
                          color: state.displayScore >= 90
                              ? Colors.greenAccent
                              : state.displayScore >= 75
                              ? Colors.amber
                              : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Suggestions
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.primarySuggestion != null) ...[
                      Text(
                        state.primarySuggestion!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: state.bestShotFound
                              ? Colors.greenAccent
                              : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (state.secondarySuggestions.isNotEmpty)
                        const SizedBox(height: 4),
                    ],
                    for (final suggestion in state.secondarySuggestions) ...[
                      Text(
                        suggestion,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (suggestion != state.secondarySuggestions.last)
                        const SizedBox(height: 2),
                    ],
                  ],
                ),
              ),
              // Best shot indicator
              if (state.bestShotFound) ...[
                const SizedBox(width: 12),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 14,
                    color: Colors.black,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
