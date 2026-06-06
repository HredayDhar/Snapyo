import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class Viewfinder extends StatelessWidget {
  final CameraController controller;

  const Viewfinder({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return CameraPreview(controller, key: const ValueKey('cameraPreview'));
  }
}
