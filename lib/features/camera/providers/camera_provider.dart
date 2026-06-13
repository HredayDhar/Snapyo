import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'camera_provider.g.dart';

class CameraInitializationException implements Exception {
  final String message;

  CameraInitializationException(this.message);

  @override
  String toString() => 'CameraInitializationException: $message';
}

@riverpod
class CameraProvider extends _$CameraProvider {
  late final StreamController<CameraImage> _frameController;
  CameraController? _controller;

  @override
  Future<CameraController> build() async {
    _frameController = StreamController<CameraImage>.broadcast();
    ref.onDispose(_disposeController);

    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraInitializationException('No camera devices found');
    }

    final controller = CameraController(
      cameras.first,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    try {
      await controller.initialize();
      await controller.startImageStream(_onFrame);
    } on CameraException catch (error) {
      throw CameraInitializationException(error.description ?? error.code);
    }

    _controller = controller;
    return controller;
  }

  Stream<CameraImage> get cameraStream => _frameController.stream;

  void _onFrame(CameraImage image) {
    if (!_frameController.isClosed) {
      _frameController.add(image);
    }
  }

  Future<void> _disposeController() async {
    if (_controller == null) {
      await _frameController.close();
      return;
    }

    final controller = _controller!;
    try {
      await controller.stopImageStream();
    } catch (_) {
      // ignore exceptions during cleanup
    }
    try {
      await controller.dispose();
    } catch (_) {
      // ignore exceptions during cleanup
    }
    _controller = null;
    if (!_frameController.isClosed) {
      await _frameController.close();
    }
  }
}
