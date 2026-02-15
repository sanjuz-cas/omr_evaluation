import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/answer_key.dart';
import '../models/omr_result.dart';

/// OMR Image Processor - Detects and grades OMR sheets
/// Note: This is a simplified version for testing. Full OpenCV implementation coming soon.
class OMRProcessor {
  /// Process an OMR sheet image and return grading results
  static Future<OMRResult> processImage(String imagePath) async {
    try {
      // Load the image file
      final File imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Image file not found');
      }

      // Read image bytes
      final Uint8List imageBytes = await imageFile.readAsBytes();

      // TODO: Implement full OpenCV bubble detection
      // For now, generate mock results for testing

      // Simulate processing delay
      await Future.delayed(const Duration(seconds: 2));

      // Generate mock roll number (random 3 digits)
      final random = math.Random();
      final String rollNumber =
          '${random.nextInt(10)}${random.nextInt(10)}${random.nextInt(10)}';

      // Generate mock student answers (random answers for each question)
      final List<int> studentAnswers = List.generate(
        AnswerKey.totalQuestions,
        (index) => random.nextInt(4), // 0=A, 1=B, 2=C, 3=D
      );

      // Grade the answers
      final int score = _gradeAnswers(studentAnswers);

      debugPrint(
          'Processed OMR: Roll=$rollNumber, Score=$score/${AnswerKey.totalQuestions}');

      return OMRResult(
        rollNumber: rollNumber,
        studentAnswers: studentAnswers,
        correctAnswers: AnswerKey.correctAnswers,
        score: score,
        totalQuestions: AnswerKey.totalQuestions,
        processedImageBytes: imageBytes, // Return original image for now
      );
    } catch (e) {
      debugPrint('Error processing OMR image: $e');
      rethrow;
    }
  }

  /// Grade student answers against answer key
  static int _gradeAnswers(List<int> studentAnswers) {
    int score = 0;

    for (int i = 0;
        i < studentAnswers.length && i < AnswerKey.correctAnswers.length;
        i++) {
      if (studentAnswers[i] == AnswerKey.correctAnswers[i]) {
        score++;
      }
    }

    return score;
  }
}
