import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class ImageConverterPayload {
  final List<Uint8List> planeBytes;
  final List<int> rowStrides;
  final List<int> pixelStrides;
  final int width;
  final int height;
  final int sensorOrientation;
  final int rawFormat;

  ImageConverterPayload({
    required this.planeBytes,
    required this.rowStrides,
    required this.pixelStrides,
    required this.width,
    required this.height,
    required this.sensorOrientation,
    required this.rawFormat,
  });
}

class ImageConverter {
  const ImageConverter._();

  static Size imageSize(CameraImage image) {
    return Size(image.width.toDouble(), image.height.toDouble());
  }

  static InputImageRotation rotation(CameraDescription camera) {
    return InputImageRotationValue.fromRawValue(camera.sensorOrientation) ??
        InputImageRotation.rotation0deg;
  }

  static InputImage toInputImage(CameraImage image, CameraDescription camera) {
    final payload = ImageConverterPayload(
      planeBytes: image.planes.map((e) => e.bytes).toList(growable: false),
      rowStrides: image.planes
          .map((e) => e.bytesPerRow)
          .toList(growable: false),
      pixelStrides: image.planes
          .map((e) => e.bytesPerPixel ?? 1)
          .toList(growable: false),
      width: image.width,
      height: image.height,
      sensorOrientation: camera.sensorOrientation,
      rawFormat: image.format.raw,
    );

    return _buildInputImage(payload);
  }
}

InputImage _buildInputImage(ImageConverterPayload payload) {
  final imageFormat =
      InputImageFormatValue.fromRawValue(payload.rawFormat) ??
      InputImageFormat.yuv_420_888;
  final rotation =
      InputImageRotationValue.fromRawValue(payload.sensorOrientation) ??
      InputImageRotation.rotation0deg;
  final bytes = payload.planeBytes.length == 1
      ? payload.planeBytes.first
      : Uint8List.fromList(payload.planeBytes.expand((e) => e).toList());

  return InputImage.fromBytes(
    bytes: bytes,
    metadata: InputImageMetadata(
      size: Size(payload.width.toDouble(), payload.height.toDouble()),
      rotation: rotation,
      format: imageFormat,
      bytesPerRow: payload.rowStrides.first,
    ),
  );
}
