import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../services/omr_processor.dart';
import '../models/omr_result.dart';
import 'results_screen.dart';

/// Camera screen for capturing OMR sheets
class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const CameraScreen({super.key, required this.cameras});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  void _initializeCamera() {
    // Use the first available camera (usually back camera)
    _controller = CameraController(
      widget.cameras.first,
      ResolutionPreset.max, // Maximum resolution for accurate bubble detection
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    _initializeControllerFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Capture an image of the OMR sheet
  Future<void> _captureImage() async {
    if (_isCapturing) return;

    setState(() {
      _isCapturing = true;
    });

    try {
      // Ensure the camera is initialized
      await _initializeControllerFuture;

      // Capture the image
      final XFile image = await _controller.takePicture();

      if (!mounted) return;

      // Show processing indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 16),
                Text('Processing OMR sheet...'),
              ],
            ),
            duration: Duration(seconds: 10),
          ),
        );
      }

      debugPrint('Image captured: ${image.path}');

      // Process the image with OMR processor
      final OMRResult result = await OMRProcessor.processImage(image.path);

      if (!mounted) return;

      // Hide processing snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      // Navigate to results screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResultsScreen(result: result),
        ),
      );
    } catch (e) {
      debugPrint('Error capturing/processing image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error processing OMR: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              fit: StackFit.expand,
              children: [
                // Camera Preview
                CameraPreview(controller: _controller),

                // Overlay Guide for A4 paper alignment
                const OverlayGuide(),

                // Capture Controls
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: CaptureButton(
                      onPressed: _captureImage,
                      isCapturing: _isCapturing,
                    ),
                  ),
                ),

                // Instructions
                const Positioned(
                  top: 60,
                  left: 0,
                  right: 0,
                  child: Text(
                    'Align OMR sheet within the frame',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        Shadow(
                          blurRadius: 4,
                          color: Colors.black,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 60,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          } else {
            return const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            );
          }
        },
      ),
    );
  }
}

/// Camera preview widget
class CameraPreview extends StatelessWidget {
  final CameraController controller;

  const CameraPreview({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return CameraPreview2(controller: controller);
  }
}

class CameraPreview2 extends StatelessWidget {
  final CameraController controller;

  const CameraPreview2({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final deviceRatio = size.width / size.height;

    return Transform.scale(
      scale: controller.value.aspectRatio / deviceRatio,
      child: Center(
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: CameraPreview3(controller: controller),
        ),
      ),
    );
  }
}

class CameraPreview3 extends StatelessWidget {
  final CameraController controller;

  const CameraPreview3({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return controller.buildPreview();
  }
}

/// Overlay guide to help users align the A4 paper
class OverlayGuide extends StatelessWidget {
  const OverlayGuide({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A4 aspect ratio is approximately 1:1.414
        const a4AspectRatio = 1 / 1.414;

        // Calculate the guide rectangle size
        final guideWidth = constraints.maxWidth * 0.85;
        final guideHeight = guideWidth / a4AspectRatio;

        final left = (constraints.maxWidth - guideWidth) / 2;
        final top = (constraints.maxHeight - guideHeight) / 2;

        return Stack(
          children: [
            // Semi-transparent overlay outside the guide
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withOpacity(0.5),
                BlendMode.srcOut,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      backgroundBlendMode: BlendMode.dstOut,
                    ),
                  ),
                  Positioned(
                    left: left,
                    top: top,
                    child: Container(
                      width: guideWidth,
                      height: guideHeight,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Guide border
            Positioned(
              left: left,
              top: top,
              child: Container(
                width: guideWidth,
                height: guideHeight,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),

            // Corner markers
            ..._buildCornerMarkers(left, top, guideWidth, guideHeight),
          ],
        );
      },
    );
  }

  List<Widget> _buildCornerMarkers(
    double left,
    double top,
    double width,
    double height,
  ) {
    const markerLength = 30.0;
    const markerWidth = 4.0;
    const markerColor = Colors.green;

    return [
      // Top-left corner
      Positioned(
        left: left - markerWidth / 2,
        top: top - markerWidth / 2,
        child: Container(
          width: markerLength,
          height: markerWidth,
          color: markerColor,
        ),
      ),
      Positioned(
        left: left - markerWidth / 2,
        top: top - markerWidth / 2,
        child: Container(
          width: markerWidth,
          height: markerLength,
          color: markerColor,
        ),
      ),

      // Top-right corner
      Positioned(
        left: left + width - markerLength + markerWidth / 2,
        top: top - markerWidth / 2,
        child: Container(
          width: markerLength,
          height: markerWidth,
          color: markerColor,
        ),
      ),
      Positioned(
        left: left + width - markerWidth / 2,
        top: top - markerWidth / 2,
        child: Container(
          width: markerWidth,
          height: markerLength,
          color: markerColor,
        ),
      ),

      // Bottom-left corner
      Positioned(
        left: left - markerWidth / 2,
        top: top + height - markerWidth / 2,
        child: Container(
          width: markerLength,
          height: markerWidth,
          color: markerColor,
        ),
      ),
      Positioned(
        left: left - markerWidth / 2,
        top: top + height - markerLength + markerWidth / 2,
        child: Container(
          width: markerWidth,
          height: markerLength,
          color: markerColor,
        ),
      ),

      // Bottom-right corner
      Positioned(
        left: left + width - markerLength + markerWidth / 2,
        top: top + height - markerWidth / 2,
        child: Container(
          width: markerLength,
          height: markerWidth,
          color: markerColor,
        ),
      ),
      Positioned(
        left: left + width - markerWidth / 2,
        top: top + height - markerLength + markerWidth / 2,
        child: Container(
          width: markerWidth,
          height: markerLength,
          color: markerColor,
        ),
      ),
    ];
  }
}

/// Shutter button for capturing images
class CaptureButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isCapturing;

  const CaptureButton({
    super.key,
    required this.onPressed,
    required this.isCapturing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isCapturing ? null : onPressed,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white,
            width: 4,
          ),
        ),
        child: Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCapturing ? Colors.grey : Colors.white,
            ),
            child: isCapturing
                ? const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
