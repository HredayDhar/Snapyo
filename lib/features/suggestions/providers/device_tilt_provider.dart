import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:snapyo/core/models/device_tilt.dart';
import 'package:snapyo/core/services/sensor_service.dart';

part 'device_tilt_provider.g.dart';

@riverpod
Stream<DeviceTilt> deviceTilt(DeviceTiltRef ref) {
  final service = const SensorService();
  return service.tiltStream();
}
