# Product Requirements Document (PRD)
**Project Name:** AutoGrade OMR Mobile
**Target Platform:** Android (via Flutter)
**Development Environment:** VS Code (Code) -> Android Studio (Emulator/Build)

## 1. Executive Summary
The goal is to build a mobile application that transforms a smartphone into an optical OMR scanner. The app will capture an image of a specific bubble-sheet format, detect the student's Roll Number (3 digits) and Answers (10 questions), grade them against a preset key, and display the result instantly without internet access.

## 2. Core Features

### A. Camera Interface
* **Live Preview:** Full-screen camera viewfinder.
* **Overlay Guide:** A static rectangular overlay on the screen to guide the user to align the A4 paper correctly.
* **Capture Controls:** A shutter button to capture the image.
* **Resolution:** Capture at maximum available resolution (no downscaling) to ensure accurate bubble detection.

### B. Image Processing (The "Grader" Engine)
* **Perspective Correction:** Detect the 4 corners of the paper and warp the perspective to get a flat top-down view.
* **Adaptive Thresholding:** Convert the image to binary to handle varying lighting conditions.
* **Roll Number Detection:** * Locate the "Roll Number" grid (3 columns x 10 rows).
    * Logic: Sort bubbles by Column (Left-to-Right), then by Row (Top-to-Bottom) to decode the 3-digit ID.
* **Answer Grading:**
    * Locate the Answer grids (2 blocks).
    * Logic: Sort bubbles by Row (Top-to-Bottom), then Left-to-Right to find marked answers.
    * Compare against the hardcoded Answer Key.

### C. Results UI
* **Score Display:** Show "Total Score: X/10".
* **Roll Number:** Show "Student ID: XXX".
* **Visual Feedback:** Display the captured image with:
    * Green boxes drawn around correct answers.
    * Red boxes drawn around incorrect answers.
    * Green boxes around detected Roll Number digits.

## 3. Technical Stack
* **Framework:** Flutter (Dart).
* **Computer Vision:** `opencv_dart` (Direct binding to OpenCV 4.x).
* **Camera:** `camera` package.
* **State Management:** `flutter_riverpod` or `provider` (Developer preference).

## 4. Constraints
* **No Downscaling:** The image processing pipeline must handle full-resolution images to maintain accuracy for small bubbles.
* **Offline Only:** All processing happens on the device.