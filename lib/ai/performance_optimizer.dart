/// Performance optimization for 60 FPS camera with smart frame throttling.
/// Ensures AI processing never blocks the UI thread.

import 'dart:async';
import 'dart:isolate';

/// Frame throttling strategy for consistent 60 FPS feel.
class FrameThrottler {
  final int targetFps;
  final int processingIntervalMs;

  int _frameCount = 0;
  int _lastProcessedFrame = 0;
  DateTime _lastProcessedTime = DateTime.now();

  FrameThrottler({
    this.targetFps = 60,
    this.processingIntervalMs =
        100, // Process AI every ~100ms = ~10 AI frames/sec
  });

  /// Returns true if frame should be processed
  bool shouldProcessFrame() {
    final now = DateTime.now();
    final timeSinceLastProcess = now
        .difference(_lastProcessedTime)
        .inMilliseconds;

    _frameCount++;

    // Process if minimum interval has passed
    if (timeSinceLastProcess >= processingIntervalMs) {
      _lastProcessedTime = now;
      _lastProcessedFrame = _frameCount;
      return true;
    }

    return false;
  }

  /// Get frame skip count for debugging/optimization
  int get frameSkipCount => _frameCount - _lastProcessedFrame;
}

/// Manages AI processing in a background isolate to prevent UI blocking.
class IsolatedAiProcessor {
  late Isolate _isolate;
  late SendPort _sendPort;
  final ReceivePort _receivePort = ReceivePort();

  bool _isInitialized = false;
  final Completer<void> _initCompleter = Completer();

  /// Initialize the isolate
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isolate = await Isolate.spawn(_aiProcessorEntry, _receivePort.sendPort);

    // Wait for isolate to send back its SendPort
    _sendPort = await _receivePort.first as SendPort;
    _isInitialized = true;
    _initCompleter.complete();
  }

  /// Send frame data to isolate for processing
  /// Returns a future that completes when processing is done
  Future<AiProcessResult> processFrameAsync(AiFrameData frameData) async {
    await _initCompleter.future;

    final responsePort = ReceivePort();
    _sendPort.send(_ProcessFrameMessage(frameData, responsePort.sendPort));

    return await responsePort.first as AiProcessResult;
  }

  /// Shutdown the isolate
  Future<void> dispose() async {
    if (_isInitialized) {
      _isolate.kill();
      _receivePort.close();
    }
  }

  /// Entry point for background isolate
  static void _aiProcessorEntry(SendPort mainSendPort) {
    final isolateReceivePort = ReceivePort();
    mainSendPort.send(isolateReceivePort.sendPort);

    isolateReceivePort.listen((dynamic message) {
      if (message is _ProcessFrameMessage) {
        try {
          // Simulate AI processing
          final result = _processAiFrame(message.frameData);
          message.responsePort.send(result);
        } catch (e) {
          message.responsePort.send(AiProcessResult.error(e.toString()));
        }
      }
    });
  }

  static AiProcessResult _processAiFrame(AiFrameData frameData) {
    // This would contain actual AI processing logic
    // Currently just returns the data back
    return AiProcessResult(
      success: true,
      processingTimeMs: 50,
      frameData: frameData,
    );
  }
}

class _ProcessFrameMessage {
  final AiFrameData frameData;
  final SendPort responsePort;

  _ProcessFrameMessage(this.frameData, this.responsePort);
}

class AiFrameData {
  final dynamic imageData; // Camera frame
  final int frameNumber;
  final DateTime timestamp;

  AiFrameData({
    required this.imageData,
    required this.frameNumber,
    required this.timestamp,
  });
}

class AiProcessResult {
  final bool success;
  final int processingTimeMs;
  final AiFrameData? frameData;
  final String? error;

  AiProcessResult({
    required this.success,
    required this.processingTimeMs,
    this.frameData,
    this.error,
  });

  factory AiProcessResult.error(String error) {
    return AiProcessResult(success: false, processingTimeMs: 0, error: error);
  }
}

/// Smart frame buffer that skips redundant processing
class AdaptiveFrameBuffer {
  final int maxBufferedFrames;
  final List<_BufferedFrame> _buffer = [];

  /// Minimum score change to trigger UI update (avoid micro-updates)
  final double scoreChangeThreshold;

  AdaptiveFrameBuffer({
    this.maxBufferedFrames = 3,
    this.scoreChangeThreshold = 2.0, // Only update UI if score changes by >2
  });

  /// Add frame and check if should process
  bool shouldProcess(double rawScore, double lastDisplayScore) {
    final scoreDelta = (rawScore - lastDisplayScore).abs();

    // Skip if score delta is negligible
    if (scoreDelta < scoreChangeThreshold) {
      return false;
    }

    return true;
  }

  void clear() => _buffer.clear();
}

class _BufferedFrame {
  final dynamic frameData;
  final DateTime timestamp;

  _BufferedFrame({required this.frameData, required this.timestamp});
}

/// GPU memory optimization - avoid storing large frame copies
class FrameMemoryOptimizer {
  static const int maxCachedFrames = 2;
  int _totalFramesProcessed = 0;

  /// Check if we should cache this frame or skip to save memory
  bool shouldCacheFrame() {
    _totalFramesProcessed++;
    // Only cache 1 in 3 frames to prevent memory bloat
    return (_totalFramesProcessed % 3) == 0;
  }

  /// Estimate memory usage for frame buffer
  int estimateMemoryUsageMb(int frameCount, int widthPixels, int heightPixels) {
    // Estimate: 4 bytes per pixel (RGBA) * frame dimensions
    final bytesPerFrame = widthPixels * heightPixels * 4;
    final totalBytes = bytesPerFrame * frameCount;
    return (totalBytes / (1024 * 1024)).ceil();
  }

  void reset() => _totalFramesProcessed = 0;
}
