# AI model assets

Place these production model files in this directory:

- `pose_landmarker_lite.task`: MediaPipe Tasks Vision Pose Landmarker model.
- `movenet_pose_classifier.tflite`: TFLite classifier that accepts 17 normalized keypoints and outputs labels in `movenet_pose_labels.txt` order.
- `scene_classifier.tflite`: optional scene classifier used by `SceneService`.

The app includes the Dart and native runtime integration. It will use heuristic pose classification when `movenet_pose_classifier.tflite` is absent, but MediaPipe pose landmarks require `pose_landmarker_lite.task`.

Useful model sources:

- MediaPipe Pose Landmarker Lite: `https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task`
- MoveNet Lightning pose estimator: `https://tfhub.dev/google/lite-model/movenet/singlepose/lightning/tflite/float16/4`

MoveNet Lightning outputs 17 pose keypoints. The six-class output required by this app (`good_pose`, `bad_pose`, `selfie_pose`, `fashion_pose`, `professional_pose`, `gym_pose`) requires a trained classifier head exported as `movenet_pose_classifier.tflite`.
