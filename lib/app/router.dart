import 'package:go_router/go_router.dart';
import '../features/camera/camera_screen.dart';
import '../features/gallery/gallery_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/camera',
  routes: [
    GoRoute(
      path: '/camera',
      name: 'camera',
      builder: (context, state) => const CameraScreen(),
    ),
    GoRoute(
      path: '/gallery',
      name: 'gallery',
      builder: (context, state) => const GalleryScreen(),
    ),
  ],
);
