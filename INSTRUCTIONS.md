I am building a Flutter app for OMR grading. 
Please help me set up the basic project structure.

1. Create a new Flutter project.
2. In `pubspec.yaml`, add these specific dependencies:
   - camera: ^0.10.5
   - path_provider: ^2.0.15
   - path: ^1.8.3
   - opencv_dart: ^1.0.0 (or latest compatible version)
   - permission_handler: ^11.0.1
3. Generate the `main.dart` file. It should verify camera permissions on startup, initialize the available cameras, and then launch a screen named `CameraScreen`.