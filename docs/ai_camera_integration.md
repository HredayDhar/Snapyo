# AI Camera Integration

## Flutter dependencies

Required entries are already in `pubspec.yaml`:

- `camera`
- `tflite_flutter`
- `google_mlkit_face_detection`
- `google_mlkit_pose_detection`
- `flutter_riverpod`
- `permission_handler`

AI assets are bundled through:

```yaml
flutter:
  assets:
    - assets/ai/
```

## Android setup

- `android/app/src/main/AndroidManifest.xml` declares `android.permission.CAMERA`.
- Hardware acceleration is enabled on the application and `MainActivity`.
- `android/app/build.gradle.kts` adds `com.google.mediapipe:tasks-vision:0.10.26`.
- `.task`, `.tflite`, and `.lite` files are stored uncompressed with `androidResources.noCompress`.

## iOS setup

- `ios/Runner/Info.plist` declares `NSCameraUsageDescription`.
- `ios/Podfile` sets iOS 15.0 and includes `MediaPipeTasksVision`.
- `ios/Runner/MediaPipePosePlugin.swift` is registered from `AppDelegate.swift`.
- The Xcode project includes `MediaPipePosePlugin.swift` in Runner sources.

## Runtime pipeline

```text
Existing CameraController image stream
-> AiController frame throttle, every 3rd frame
-> MediaPipeService native platform channel
-> 33 MediaPipe pose landmarks
-> PoseConverter 17-keypoint MoveNet format
-> MoveNetClassifier TFLite classifier or heuristic fallback
-> SuggestionEngine rule + model suggestions
-> PoseOverlayPainter and camera suggestion panel
```

`MoveNetClassifier` expects a custom TFLite classifier trained on MoveNet-style 17-keypoint input with labels in `assets/ai/movenet_pose_labels.txt`. The public MoveNet Lightning model is a keypoint estimator, not a six-class photography-pose classifier.

## Performance strategy

- The existing camera stream is reused; no camera controller replacement.
- AI processing is skipped while a previous frame is still in flight.
- Frames are sampled every third camera frame with a 65 ms minimum interval.
- MediaPipe native bridges try GPU/Metal first and fall back to CPU.
- Scene classification is cached for about 900 ms.
- TFLite classifier uses two threads by default.

## Example output

```json
{
  "score": 88,
  "suggestions": ["Perfect pose"],
  "poseLandmarks": {
    "processingTimeMs": 42,
    "accelerationMode": "gpu",
    "landmarkCount": 33,
    "landmarks": {
      "leftShoulder": {"x": 0.41, "y": 0.34, "z": -0.08, "visibility": 0.96},
      "rightShoulder": {"x": 0.58, "y": 0.35, "z": -0.07, "visibility": 0.95},
      "leftWrist": {"x": 0.33, "y": 0.57, "z": -0.12, "visibility": 0.88}
    }
  },
  "poseClassification": {
    "label": "good_pose",
    "confidence": 0.91,
    "modelAvailable": true
  }
}
```
