import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/camera_screen.dart';

/// List of available cameras on the device
List<CameraDescription> cameras = [];

Future<void> main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Request camera permission
  final cameraPermissionStatus = await _requestCameraPermission();

  if (cameraPermissionStatus) {
    // Initialize available cameras
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      debugPrint('Error initializing cameras: ${e.description}');
    }
  }

  runApp(const AutoGradeOMRApp());
}

/// Request camera permission from the user
Future<bool> _requestCameraPermission() async {
  final status = await Permission.camera.request();

  if (status.isGranted) {
    debugPrint('Camera permission granted');
    return true;
  } else if (status.isDenied) {
    debugPrint('Camera permission denied');
    return false;
  } else if (status.isPermanentlyDenied) {
    debugPrint('Camera permission permanently denied');
    // Open app settings so user can manually grant permission
    await openAppSettings();
    return false;
  }

  return false;
}

class AutoGradeOMRApp extends StatelessWidget {
  const AutoGradeOMRApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AutoGrade OMR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: cameras.isNotEmpty
          ? CameraScreen(cameras: cameras)
          : const PermissionDeniedScreen(),
    );
  }
}

/// Screen shown when camera permission is denied or no cameras available
class PermissionDeniedScreen extends StatelessWidget {
  const PermissionDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 80,
                color: Colors.grey,
              ),
              const SizedBox(height: 24),
              const Text(
                'Camera Permission Required',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'This app needs camera access to scan OMR sheets. '
                'Please grant camera permission in your device settings.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                  await openAppSettings();
                },
                icon: const Icon(Icons.settings),
                label: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
