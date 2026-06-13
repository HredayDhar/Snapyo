import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/ai/coach_mode.dart';

part 'camera_settings_provider.g.dart';

final coachModeProvider = StateProvider.autoDispose<CoachMode>((ref) {
  return CoachMode.portrait;
});

@riverpod
class GridOverlay extends _$GridOverlay {
  @override
  bool build() {
    return true;
  }

  void toggle() {
    state = !state;
  }
}
