import 'dart:typed_data';
import '../constants/answer_key.dart';

/// Result of OMR sheet processing and grading
class OMRResult {
  /// Student's roll number (3 digits)
  final String rollNumber;

  /// Student's answers (0=A, 1=B, 2=C, 3=D, -1=No answer)
  final List<int> studentAnswers;

  /// Correct answers from answer key
  final List<int> correctAnswers;

  /// Student's score
  final int score;

  /// Total number of questions
  final int totalQuestions;

  /// Processed image with markings (as JPEG bytes)
  final Uint8List processedImageBytes;

  OMRResult({
    required this.rollNumber,
    required this.studentAnswers,
    required this.correctAnswers,
    required this.score,
    required this.totalQuestions,
    required this.processedImageBytes,
  });

  /// Get percentage score
  double get percentage => (score / totalQuestions) * 100;

  /// Check if a specific question was answered correctly
  bool isCorrect(int questionIndex) {
    if (questionIndex < 0 || questionIndex >= studentAnswers.length) {
      return false;
    }
    return studentAnswers[questionIndex] == correctAnswers[questionIndex];
  }

  /// Get student's answer as a letter (A, B, C, D, or ?)
  String getStudentAnswerLetter(int questionIndex) {
    if (questionIndex < 0 || questionIndex >= studentAnswers.length) {
      return '?';
    }
    final answerIndex = studentAnswers[questionIndex];
    return answerIndex == -1 ? '?' : AnswerKey.indexToLetter(answerIndex);
  }

  /// Get correct answer as a letter
  String getCorrectAnswerLetter(int questionIndex) {
    if (questionIndex < 0 || questionIndex >= correctAnswers.length) {
      return '?';
    }
    return AnswerKey.indexToLetter(correctAnswers[questionIndex]);
  }

  /// Get pass/fail status (assuming 50% is passing)
  bool get isPassing => percentage >= 50;

  /// Get grade letter (A, B, C, D, F)
  String get gradeLetter {
    if (percentage >= 90) return 'A';
    if (percentage >= 80) return 'B';
    if (percentage >= 70) return 'C';
    if (percentage >= 60) return 'D';
    return 'F';
  }
}
