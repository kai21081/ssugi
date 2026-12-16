import 'package:material_ui/material_ui.dart';

import '../session_progress.dart';

/// Score and list of mistakes shown when a practice session ends.
class SessionSummary extends StatelessWidget {
  const SessionSummary({
    super.key,
    required this.outcomes,
    required this.onRestart,
  });

  final List<QuestionOutcome> outcomes;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final correct = outcomes.where((o) => o.isCorrect).length;
    final wrong = outcomes.where((o) => !o.isCorrect).toList();
    final perfect = wrong.isEmpty;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          perfect ? Icons.emoji_events : Icons.check_circle_outline,
          size: 72,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          '${outcomes.length}문제 중 $correct문제 맞았어요',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          perfect ? '모두 맞았어요! 참 잘했어요.' : '틀린 문제를 다시 살펴봐요.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        for (final o in wrong)
          Card(
            child: ListTile(
              leading: Icon(Icons.close, color: theme.colorScheme.error),
              title: Text(o.correctAnswer),
              subtitle: Text(
                [
                  o.question,
                  if (o.userAnswer != null) '내 답: ${o.userAnswer}',
                ].join('\n'),
              ),
            ),
          ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onRestart,
          icon: const Icon(Icons.refresh),
          label: const Text('다시 하기'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('처음으로'),
        ),
      ],
    );
  }
}
