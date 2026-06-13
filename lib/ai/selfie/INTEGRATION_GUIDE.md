## 🤳 Selfie System Integration Guide

Complete step-by-step guide to integrate the AI selfie intelligence system into your camera screen.

---

## 📋 Prerequisites

✅ Flutter 3.0+
✅ Existing camera system working
✅ MediaPipe + MoveNet integrated
✅ Riverpod state management
✅ All new selfie system files added to `lib/ai/selfie/`

---

## 🚀 Integration Steps

### Step 1: Update Camera Screen with Live Guidance

Add to your camera screen's `_IphoneCameraScreenState`:

```dart
// Add to class variables
late BestMomentDetector _bestMomentDetector;
String? _guidanceMessage;
int _momentScore = 0;
late StreamSubscription _momentSubscription;

@override
void initState() {
  super.initState();
  _bestMomentDetector = BestMomentDetector();
  // Listen to AI analysis and update moment detection
  _momentSubscription = ref
      .read(aiAnalysisProvider)
      .listen((analysis) {
    if (analysis != null) {
      final result = _bestMomentDetector.analyzeFrame(analysis);
      setState(() {
        _momentScore = result.momentScore;
        _guidanceMessage = result.guidance.isNotEmpty 
            ? result.guidance.first 
            : null;
      });
    }
  });
}

@override
void dispose() {
  _momentSubscription.cancel();
  _bestMomentDetector.reset();
  super.dispose();
}
```

### Step 2: Update Capture Button with Burst Capture

Modify `_handleCapture()` method:

```dart
void _handleCapture() async {
  final cameraController = ref.read(cameraProviderProvider).valueOrNull;
  if (cameraController == null) return;

  try {
    // Get burst manager
    final burstManager = ref.read(burstCaptureManagerProvider);
    
    // Start burst capture
    final burstResult = await burstManager.captureBurst(cameraController);
    
    if (burstResult.success) {
      // Capture frames for AI analysis
      final aiAnalyses = <AiFrameAnalysis>[];
      
      // Get AI analysis for each burst frame
      // This assumes you can re-process each frame through AI
      for (final frame in burstResult.frames) {
        // Process frame through AI (simplified - adapt to your system)
        final analysis = await _analyzeImage(frame.imagePath);
        aiAnalyses.add(analysis);
      }
      
      // Analyze burst and select best selfie
      ref.read(bestSelfieAnalysisProvider.notifier)
          .analyzeBurst(burstResult.frames, aiAnalyses);
      
      // Navigate to selfie result screen
      _navigateToSelfieResult(burstResult, aiAnalyses);
    } else {
      _showError(burstResult.error ?? 'Capture failed');
    }
  } catch (e) {
    print('Error capturing burst: $e');
    _showError('Capture failed');
  }
}

Future<AiFrameAnalysis> _analyzeImage(String imagePath) async {
  // This depends on your existing AI system
  // Adapt to call your AI analysis on a still image
  final image = await File(imagePath).readAsBytes();
  final controller = ref.read(aiControllerProvider);
  return controller.analyzeStaticImage(image);
}
```

### Step 3: Add Real-Time Guidance UI

Add to your camera screen stack (in `build()` method):

```dart
// Add to the Stack children (overlay on camera preview)
Positioned(
  top: 100,
  left: 0,
  right: 0,
  child: Column(
    children: [
      // Moment score display
      Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Score: $_momentScore/100',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_momentScore > 85)
              Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check_circle, color: Colors.green),
              )
          ],
        ),
      ),
      SizedBox(height: 12),
      // Guidance message
      if (_guidanceMessage != null)
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _guidanceMessage!,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ),
    ],
  ),
),
```

### Step 4: Create Selfie Result Screen

Create new file: `lib/features/camera/screens/selfie_result_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapyo/ai/selfie/best_selfie_analyzer.dart';
import 'package:snapyo/ai/selfie/burst_capture_manager.dart';
import 'package:snapyo/ai/selfie/face_enhancement_engine.dart';
import 'package:snapyo/features/camera/providers/selfie_providers.dart';

class SelfieResultScreen extends ConsumerStatefulWidget {
  final List<BurstFrame> frames;
  final BestSelfieAnalysisResult analysis;
  final List<FaceEnhancementResult>? enhancements;

  const SelfieResultScreen({
    Key? key,
    required this.frames,
    required this.analysis,
    this.enhancements,
  }) : super(key: key);

  @override
  ConsumerState<SelfieResultScreen> createState() => _SelfieResultScreenState();
}

class _SelfieResultScreenState extends ConsumerState<SelfieResultScreen> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final best = widget.analysis.bestSelfie;
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Large preview of best selfie
          PageView.builder(
            controller: _pageController,
            onPageChanged: (page) {
              setState(() {
                _currentPage = page;
              });
            },
            itemCount: widget.frames.length,
            itemBuilder: (context, index) {
              final frame = widget.frames[index];
              return Image.file(
                File(frame.imagePath),
                fit: BoxFit.cover,
              );
            },
          ),

          // Header with score
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Text('BEST SELFIE ⭐ ${best.score}/100'),
              centerTitle: true,
            ),
          ),

          // Footer with info and actions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.9)],
                ),
              ),
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Recommendation
                  Text(
                    widget.analysis.recommendation,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 12),

                  // Strengths
                  Text(
                    'Why this photo:',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                    ),
                  ),
                  ...best.quality.strengths.map((strength) =>
                    Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        '• $strength',
                        style: TextStyle(color: Colors.green[300], fontSize: 13),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _saveSelfie(context, best.frame),
                          child: Text('Save'),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Retake'),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 12),

                  // Ranked alternatives
                  if (widget.analysis.rankedSelfies.length > 1)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Other shots:',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          height: 60,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: widget.analysis.rankedSelfies.length,
                            itemBuilder: (context, index) {
                              final ranked = widget.analysis.rankedSelfies[index];
                              return GestureDetector(
                                onTap: () {
                                  _pageController.animateToPage(
                                    index,
                                    duration: Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                                child: Container(
                                  margin: EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _currentPage == index 
                                          ? Colors.blue 
                                          : Colors.grey[600]!,
                                      width: 2,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.file(
                                      File(ranked.frame.imagePath),
                                      width: 60,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _saveSelfie(BuildContext context, BurstFrame frame) {
    // Save to gallery and navigate back
    // Implementation depends on your storage system
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Selfie saved!')),
    );
    Navigator.pop(context);
  }
}
```

### Step 5: Add Route to Selfie Result Screen

In your routing file, add:

```dart
GoRoute(
  path: '/selfie-result',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    return SelfieResultScreen(
      frames: extra['frames'] as List<BurstFrame>,
      analysis: extra['analysis'] as BestSelfieAnalysisResult,
      enhancements: extra['enhancements'] as List<FaceEnhancementResult>?,
    );
  },
),
```

### Step 6: Navigate to Result Screen

In your capture handler:

```dart
void _navigateToSelfieResult(
  BurstCaptureResult burst,
  List<AiFrameAnalysis> analyses,
) {
  // Generate enhancements for best frame
  final enhancements = <FaceEnhancementResult>[];
  for (final analysis in analyses) {
    final enhancement = 
        FaceEnhancementEngine.createEnhancementResult(
      analysis,
      FaceEnhancementEngine.recommendEnhancementLevel(analysis),
    );
    enhancements.add(enhancement);
  }

  context.push(
    '/selfie-result',
    extra: {
      'frames': burst.frames,
      'analysis': ref.read(bestSelfieAnalysisProvider).value,
      'enhancements': enhancements,
    },
  );
}
```

---

## 🧪 Testing

### Test 1: Live Guidance
- Open selfie camera
- Should see "Score: XX/100" at top
- Move face around → score should change
- As you center face → score increases
- When score >85 and stable → shows checkmark

### Test 2: Burst Capture
- Tap capture button
- Should capture 7 frames (takes ~2 seconds)
- No UI freeze during capture
- All frames visible in result screen

### Test 3: Best Selection
- Burst completes
- Result shows "BEST SELFIE ⭐ 87/100"
- Other shots list shows alternatives
- Can tap alternatives to preview

### Test 4: Auto-Retake
- Take a burst in dark lighting
- If best score <60 → auto-retake triggers
- Shows reason and suggestions
- Can retake immediately
- Max 3 retakes enforced

### Test 5: Enhancement
- After capture, enhancement recommended
- Screenshot before/after if applicable
- Enhancement enhances (doesn't ruin)

---

## 📊 Debugging

### Check moment detector updates:
```dart
// Add to camera screen initState
_debugMomentStream = ref.watch(bestMomentStreamProvider).listen((result) {
  print('Moment score: ${result.momentScore}');
  print('Guidance: ${result.guidance}');
});
```

### Check burst frames:
```dart
final manager = ref.read(burstCaptureManagerProvider);
final stats = manager.getStatistics();
print('Captured ${stats.totalFrames} frames');
print('Average interval: ${stats.averageInterval}');
```

### Check analysis results:
```dart
final analysis = ref.watch(bestSelfieAnalysisProvider);
if (analysis.hasValue && analysis.value != null) {
  print('Best score: ${analysis.value!.bestSelfie.score}');
  print('Total frames analyzed: ${analysis.value!.stats.totalFrames}');
}
```

---

## ⚡ Performance Optimization

### Reduce AI analysis overhead:
```dart
// Process only key frames instead of all
final keyFrames = <AiFrameAnalysis>[];
for (int i = 0; i < analyses.length; i += 2) {
  keyFrames.add(analyses[i]);
}
// Analyze keyFrames only
```

### Use image compression:
```dart
// Compress burst frames before analysis
final compressedFrames = await Future.wait(
  frames.map((f) => _compressImage(f))
);
```

### Batch AI processing:
```dart
// Process frames in parallel isolates
await Future.wait(
  frames.map((f) => compute(_analyzeImageIsolate, f))
);
```

---

## ✅ Integration Checklist

- [ ] All selfie system files in `lib/ai/selfie/`
- [ ] Providers file in `lib/features/camera/providers/`
- [ ] Live guidance UI added to camera screen
- [ ] Burst capture handler implemented
- [ ] Result screen created and routed
- [ ] Auto-retake logic integrated
- [ ] Face enhancement engine connected
- [ ] Tested on physical device
- [ ] Moment detector updating in real-time
- [ ] Burst captures all frames
- [ ] Best selection works correctly
- [ ] Auto-retake triggers appropriately
- [ ] Result UI displays correctly
- [ ] Performance acceptable (<3s total)
- [ ] No memory leaks after 5+ minutes

---

## 🎉 Success Indicators

✅ Working if:
- Live score visible and updating
- Guidance helpful and accurate  
- Burst captures without UI freeze
- Best photo is truly best
- Result screen shows all info
- Alternative frames browsable
- Auto-retake working (when needed)
- Enhancement applied (if applicable)
- Performance smooth throughout

---

**Your selfie system is ready for production!** 🚀
