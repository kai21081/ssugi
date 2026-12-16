/// One finished question in a practice session.
class QuestionOutcome {
  const QuestionOutcome({
    required this.question,
    required this.correctAnswer,
    required this.isCorrect,
    this.userAnswer,
  });

  final String question;
  final String correctAnswer;
  final String? userAnswer;
  final bool isCorrect;
}
