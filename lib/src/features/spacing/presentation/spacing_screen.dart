import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/widgets/korean_voice_warning.dart';
import '../../../common/widgets/session_summary.dart';
import 'spacing_controller.dart';

class SpacingScreen extends ConsumerWidget {
  const SpacingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(spacingControllerProvider);
    final controller = ref.read(spacingControllerProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('띄어쓰기'),
        actions: [
          if (!state.finished)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text('${state.index + 1} / ${state.questions.length}'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: state.finished
            ? SessionSummary(
                outcomes: state.outcomes,
                onRestart: () => ref.invalidate(spacingControllerProvider),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const KoreanVoiceWarning(),
                  Text(
                    '글자 사이를 눌러 띄어 쓸 곳을 표시하세요.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: controller.speak,
                      icon: const Icon(Icons.volume_up),
                      label: const Text('문장 듣기'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SpacingBoard(state: state, onToggle: controller.toggleGap),
                  const SizedBox(height: 24),
                  if (!state.checked)
                    FilledButton(
                      onPressed: controller.check,
                      child: const Text('확인하기'),
                    )
                  else
                    _Feedback(state: state, onNext: controller.next),
                ],
              ),
      ),
    );
  }
}

class _SpacingBoard extends StatelessWidget {
  const _SpacingBoard({required this.state, required this.onToggle});

  final SpacingState state;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final question = state.current;
    return Wrap(
      alignment: WrapAlignment.center,
      runSpacing: 12,
      children: [
        for (var i = 0; i < question.letters.length; i++) ...[
          _LetterBox(question.letters[i]),
          if (i < question.gapCount)
            _Gap(
              key: ValueKey('gap-$i'),
              status: _statusOf(i),
              onTap: state.checked ? null : () => onToggle(i),
            ),
        ],
      ],
    );
  }

  _GapStatus _statusOf(int gap) {
    final selected = state.selectedGaps.contains(gap);
    if (!state.checked) {
      return selected ? _GapStatus.selected : _GapStatus.empty;
    }
    if (state.missingGaps.contains(gap)) return _GapStatus.missing;
    if (state.extraGaps.contains(gap)) return _GapStatus.extra;
    return selected ? _GapStatus.correct : _GapStatus.empty;
  }
}

class _LetterBox extends StatelessWidget {
  const _LetterBox(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 40,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(letter, style: theme.textTheme.headlineSmall),
    );
  }
}

enum _GapStatus { empty, selected, correct, missing, extra }

class _Gap extends StatelessWidget {
  const _Gap({super.key, required this.status, required this.onTap});

  final _GapStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (width, icon, color) = switch (status) {
      _GapStatus.empty => (14.0, null, scheme.outlineVariant),
      _GapStatus.selected => (28.0, Icons.keyboard_arrow_down, scheme.primary),
      _GapStatus.correct => (28.0, Icons.check, scheme.primary),
      _GapStatus.missing => (28.0, Icons.keyboard_arrow_down, scheme.error),
      _GapStatus.extra => (28.0, Icons.close, scheme.error),
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        // Keep the tap target wide even when the gap looks narrow.
        width: width + 8,
        height: 48,
        child: Center(
          child: icon == null
              ? Container(width: 2, height: 20, color: color)
              : Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.state, required this.onNext});

  final SpacingState state;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final correct = state.isCorrect;
    final color = correct ? theme.colorScheme.primary : theme.colorScheme.error;
    final last = state.index + 1 >= state.questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          correct ? '맞았어요!' : '빨간 표시를 확인해 봐요',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(color: color),
        ),
        if (!correct)
          Text(
            '∨ 띄어야 할 곳   × 붙여야 할 곳',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.current.sentence,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(state.current.explanation),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onNext, child: Text(last ? '결과 보기' : '다음')),
      ],
    );
  }
}
