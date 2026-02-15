/// Answer key for OMR grading
/// Contains the correct answers for the 10 questions
class AnswerKey {
  // Correct answers for questions 1-10
  // A = 0, B = 1, C = 2, D = 3
  static const List<int> correctAnswers = [
    1, // Q1: B
    2, // Q2: C
    0, // Q3: A
    3, // Q4: D
    1, // Q5: B
    2, // Q6: C
    0, // Q7: A
    3, // Q8: D
    1, // Q9: B
    0, // Q10: A
  ];

  /// Convert answer index to letter (0->A, 1->B, 2->C, 3->D)
  static String indexToLetter(int index) {
    const letters = ['A', 'B', 'C', 'D'];
    return index >= 0 && index < letters.length ? letters[index] : '?';
  }

  /// Convert letter to index (A->0, B->1, C->2, D->3)
  static int letterToIndex(String letter) {
    const letterMap = {'A': 0, 'B': 1, 'C': 2, 'D': 3};
    return letterMap[letter.toUpperCase()] ?? -1;
  }

  /// Get the correct answer letter for a question number (1-indexed)
  static String getCorrectAnswer(int questionNumber) {
    if (questionNumber < 1 || questionNumber > correctAnswers.length) {
      return '?';
    }
    return indexToLetter(correctAnswers[questionNumber - 1]);
  }

  /// Total number of questions
  static int get totalQuestions => correctAnswers.length;
}
