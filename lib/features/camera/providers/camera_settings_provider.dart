import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'camera_settings_provider.g.dart';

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
