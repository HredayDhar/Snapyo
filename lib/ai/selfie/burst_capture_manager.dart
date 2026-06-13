/// Burst capture manager - handles rapid multi-frame capture for selfie selection.

import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';

/// Represents a single burst frame
class BurstFrame {
  final String frameId;
  final String imagePath;
  final Uint8List? imageBytes;
  final DateTime capturedAt;
  final int sequenceNumber;

  BurstFrame({
    required this.frameId,
    required this.imagePath,
    required this.imageBytes,
    required this.capturedAt,
    required this.sequenceNumber,
  });

  Map<String, dynamic> toJson() => {
    'frameId': frameId,
    'imagePath': imagePath,
    'capturedAt': capturedAt.toIso8601String(),
    'sequenceNumber': sequenceNumber,
  };
}

/// Burst capture result
class BurstCaptureResult {
  final List<BurstFrame> frames;
  final Duration capturedDuration;
  final int totalFrames;
  final bool success;
  final String? error;

  BurstCaptureResult({
    required this.frames,
    required this.capturedDuration,
    required this.totalFrames,
    required this.success,
    this.error,
  });

  factory BurstCaptureResult.error(String message) => BurstCaptureResult(
    frames: [],
    capturedDuration: Duration.zero,
    totalFrames: 0,
    success: false,
    error: message,
  );

  Map<String, dynamic> toJson() => {
    'frames': frames.map((f) => f.toJson()).toList(),
    'capturedDuration': capturedDuration.toString(),
    'totalFrames': totalFrames,
    'success': success,
    'error': error,
  };
}

/// Manages burst capture for selfies
class BurstCaptureManager {
  final int burstCount; // Number of frames to capture (5-10)
  final Duration intervalBetweenFrames; // 200-300ms typical
  final bool storeInMemory; // Store images in memory or file system

  final List<BurstFrame> _capturedFrames = [];
  bool _isCapturing = false;

  BurstCaptureManager({
    this.burstCount = 7,
    this.intervalBetweenFrames = const Duration(milliseconds: 250),
    this.storeInMemory = true,
  });

  /// Check if currently capturing
  bool get isCapturing => _isCapturing;

  /// Get captured frames
  List<BurstFrame> get frames => List.unmodifiable(_capturedFrames);

  /// Clear captured frames
  void clear() {
    _capturedFrames.clear();
  }

  /// Capture burst of frames from camera
  Future<BurstCaptureResult> captureBurst(CameraController controller) async {
    if (_isCapturing) {
      return BurstCaptureResult.error('Already capturing');
    }

    if (!controller.value.isInitialized) {
      return BurstCaptureResult.error('Camera not initialized');
    }

    _isCapturing = true;
    _capturedFrames.clear();

    final startTime = DateTime.now();

    try {
      for (int i = 0; i < burstCount; i++) {
        try {
          // Capture frame
          final xFile = await controller.takePicture();

          final frame = BurstFrame(
            frameId: 'burst_${i}_${startTime.millisecondsSinceEpoch}',
            imagePath: xFile.path,
            imageBytes: storeInMemory ? await xFile.readAsBytes() : null,
            capturedAt: DateTime.now(),
            sequenceNumber: i,
          );

          _capturedFrames.add(frame);

          // Wait before next capture (except last frame)
          if (i < burstCount - 1) {
            await Future.delayed(intervalBetweenFrames);
          }
        } catch (e) {
          // Log error but continue capturing
          print('Error capturing frame $i: $e');
        }
      }

      _isCapturing = false;

      if (_capturedFrames.isEmpty) {
        return BurstCaptureResult.error('No frames captured');
      }

      return BurstCaptureResult(
        frames: _capturedFrames,
        capturedDuration: DateTime.now().difference(startTime),
        totalFrames: _capturedFrames.length,
        success: true,
      );
    } catch (e) {
      _isCapturing = false;
      return BurstCaptureResult.error('Burst capture failed: $e');
    }
  }

  /// Get frame at index
  BurstFrame? getFrame(int index) {
    if (index < 0 || index >= _capturedFrames.length) return null;
    return _capturedFrames[index];
  }

  /// Save all frames to permanent storage
  Future<List<String>> saveFramesToGallery() async {
    final savedPaths = <String>[];

    try {
      final tempDir = await getTemporaryDirectory();

      for (final frame in _capturedFrames) {
        if (frame.imageBytes != null) {
          final savePath =
              '${tempDir.path}/burst_${frame.sequenceNumber}_${frame.capturedAt.millisecondsSinceEpoch}.jpg';
          final file = File(savePath);
          await file.writeAsBytes(frame.imageBytes!);
          savedPaths.add(savePath);
        } else {
          // Already on disk
          savedPaths.add(frame.imagePath);
        }
      }

      return savedPaths;
    } catch (e) {
      print('Error saving frames: $e');
      return savedPaths;
    }
  }

  /// Delete frame by index
  void deleteFrame(int index) {
    if (index >= 0 && index < _capturedFrames.length) {
      _capturedFrames.removeAt(index);
    }
  }

  /// Get burst statistics
  BurstStatistics getStatistics() {
    if (_capturedFrames.isEmpty) {
      return BurstStatistics(
        totalFrames: 0,
        averageInterval: Duration.zero,
        totalDuration: Duration.zero,
      );
    }

    final durations = <Duration>[];
    for (int i = 1; i < _capturedFrames.length; i++) {
      durations.add(
        _capturedFrames[i].capturedAt.difference(
          _capturedFrames[i - 1].capturedAt,
        ),
      );
    }

    final avgInterval = durations.isEmpty
        ? Duration.zero
        : Duration(
            milliseconds:
                durations
                    .map((d) => d.inMilliseconds)
                    .reduce((a, b) => a + b) ~/
                durations.length,
          );

    final totalDuration = _capturedFrames.isEmpty
        ? Duration.zero
        : _capturedFrames.last.capturedAt.difference(
            _capturedFrames.first.capturedAt,
          );

    return BurstStatistics(
      totalFrames: _capturedFrames.length,
      averageInterval: avgInterval,
      totalDuration: totalDuration,
    );
  }

  /// Release frame data to free memory
  void releaseFrameMemory(int index) {
    if (index >= 0 && index < _capturedFrames.length) {
      // In a real implementation, this would release the imageBytes
      // For now, it's a placeholder
    }
  }

  /// Release all frame data
  void releaseAllMemory() {
    // In a real implementation, this would clear all imageBytes
    _capturedFrames.clear();
  }
}

/// Statistics about burst capture
class BurstStatistics {
  final int totalFrames;
  final Duration averageInterval;
  final Duration totalDuration;

  BurstStatistics({
    required this.totalFrames,
    required this.averageInterval,
    required this.totalDuration,
  });

  Map<String, dynamic> toJson() => {
    'totalFrames': totalFrames,
    'averageInterval': averageInterval.toString(),
    'totalDuration': totalDuration.toString(),
  };
}
