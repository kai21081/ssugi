import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/widgets/session_summary.dart';
import '../domain/grammar_question.dart';
import 'grammar_controller.dart';

class GrammarScreen extends ConsumerWidget {
  const GrammarScreen({super.key, this.category});

  /// The category to practise, or null for every category.
  final GrammarCategory? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = grammarControllerProvider(category);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('문법 · ${category?.label ?? '모두 섞어서'}'),
        actions: [
          if (!state.finished)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text('${state.index + 1} / ${state.rounds.length}'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: state.finished
            ? SessionSummary(
                outcomes: state.outcomes,
                onRestart: () => ref.invalidate(provider),
              )
            : _QuestionView(state: state, controller: controller),
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.state, required this.controller});

  final GrammarState state;
  final GrammarController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final round = state.current;
    final question = round.question;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Chip(label: Text(question.category.label)),
        const SizedBox(height: 16),
        Text('빈칸에 알맞은 말을 고르세요.', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 16),
        Text(
          question.prompt.replaceFirst('___', ' ____ '),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 32),
        for (final choice in round.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChoiceButton(
              label: choice,
              status: _statusOf(choice),
              onPressed: state.answered
                  ? null
                  : () => controller.choose(choice),
            ),
          ),
        if (state.answered) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.isCorrect ? '맞았어요!' : '아쉬워요!',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: state.isCorrect
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(question.completed, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(question.explanation),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: controller.next,
            child: Text(
              state.index + 1 >= state.rounds.length ? '결과 보기' : '다음',
            ),
          ),
        ],
      ],
    );
  }

  _ChoiceStatus _statusOf(String choice) {
    if (!state.answered) return _ChoiceStatus.idle;
    if (choice == state.current.question.answer) return _ChoiceStatus.correct;
    if (choice == state.selected) return _ChoiceStatus.wrong;
    return _ChoiceStatus.idle;
  }
}

enum _ChoiceStatus { idle, correct, wrong }

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.status,
    required this.onPressed,
  });

  final String label;
  final _ChoiceStatus status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      _ChoiceStatus.idle => null,
      _ChoiceStatus.correct => scheme.primary,
      _ChoiceStatus.wrong => scheme.error,
    };
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        side: color == null ? null : BorderSide(color: color, width: 2),
        foregroundColor: color,
        disabledForegroundColor: color,
      ),
      child: Text(label, style: const TextStyle(fontSize: 20)),
    );
  }
}
