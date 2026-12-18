import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/text_normalizer.dart';
import '../../../common/widgets/korean_voice_warning.dart';
import '../../../common/widgets/session_summary.dart';
import '../../../services/handwriting_recognizer.dart';
import '../domain/dictation_item.dart';
import 'dictation_controller.dart';
import 'handwriting_pad.dart';
import 'handwriting_pad_controller.dart';
import 'syllable_grid.dart';

class DictationScreen extends ConsumerStatefulWidget {
  const DictationScreen({super.key, required this.source});

  final DictationSource source;

  @override
  ConsumerState<DictationScreen> createState() => _DictationScreenState();
}

class _DictationScreenState extends ConsumerState<DictationScreen> {
  final _padKey = GlobalKey();

  DictationController get _controller =>
      ref.read(dictationControllerProvider(widget.source).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.speak();
    });
  }

  void _check() {
    final size = _padKey.currentContext?.size ?? Size.zero;
    _controller.check(width: size.width, height: size.height);
  }

  void _restart() {
    ref.invalidate(dictationControllerProvider(widget.source));
    _controller.speak();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dictationControllerProvider(widget.source));
    final finished = state.phase == DictationPhase.finished;

    return Scaffold(
      appBar: AppBar(
        title: Text('받아쓰기 · ${widget.source.label}'),
        actions: [
          if (!finished)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text('${state.index + 1} / ${state.items.length}'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: finished
            ? SessionSummary(outcomes: state.outcomes, onRestart: _restart)
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const KoreanVoiceWarning(),
                    const _RecognizerStatus(),
                    _ListenButtons(
                      hasContext: state.current.hasContext,
                      onSpeak: () => _controller.speak(),
                      onSpeakSlow: () => _controller.speak(slow: true),
                      onSpeakContext: () => _controller.speakContext(),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: HandwritingPad(
                        key: _padKey,
                        enabled: state.phase == DictationPhase.writing,
                      ),
                    ),
                    if (state.phase == DictationPhase.writing)
                      const _PadTools(),
                    const SizedBox(height: 8),
                    SyllableGrid(
                      source: widget.source,
                      expectedCount: syllableCount(state.current.answer),
                    ),
                    const SizedBox(height: 12),
                    _BottomPanel(
                      state: state,
                      controller: _controller,
                      onCheck: _check,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RecognizerStatus extends ConsumerWidget {
  const _RecognizerStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(handwritingReadyProvider);
    final small = Theme.of(context).textTheme.bodySmall;
    final Widget? child = switch (ready) {
      AsyncData(value: true) => null,
      AsyncLoading() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text('한국어 손글씨 모델을 내려받고 있어요 (처음 한 번만)…', style: small),
          ),
        ],
      ),
      AsyncError(:final error) => Column(
        children: [
          Text(
            '자동 채점을 준비하지 못했어요. 정답을 보고 스스로 확인해요.',
            textAlign: TextAlign.center,
            style: small,
          ),
          Text('($error)', textAlign: TextAlign.center, style: small),
          TextButton(
            onPressed: () => ref.invalidate(handwritingReadyProvider),
            child: const Text('다시 시도'),
          ),
        ],
      ),
      AsyncData() => Text(
        '이 기기에서는 자동 채점을 쓸 수 없어요. 정답을 보고 스스로 확인해요.',
        textAlign: TextAlign.center,
        style: small,
      ),
    };
    if (child == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: child);
  }
}

class _ListenButtons extends StatelessWidget {
  const _ListenButtons({
    required this.hasContext,
    required this.onSpeak,
    required this.onSpeakSlow,
    required this.onSpeakContext,
  });

  final bool hasContext;
  final VoidCallback onSpeak;
  final VoidCallback onSpeakSlow;
  final VoidCallback onSpeakContext;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: onSpeak,
          icon: const Icon(Icons.volume_up),
          label: const Text('듣기'),
        ),
        OutlinedButton.icon(
          onPressed: onSpeakSlow,
          icon: const Icon(Icons.slow_motion_video),
          label: const Text('천천히'),
        ),
        if (hasContext)
          OutlinedButton.icon(
            onPressed: onSpeakContext,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('문장으로 듣기'),
          ),
      ],
    );
  }
}

class _PadTools extends ConsumerWidget {
  const _PadTools();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pad = ref.read(handwritingPadProvider.notifier);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton.icon(
          onPressed: pad.undo,
          icon: const Icon(Icons.undo),
          label: const Text('한 획 지우기'),
        ),
        TextButton.icon(
          onPressed: pad.clear,
          icon: const Icon(Icons.delete_outline),
          label: const Text('모두 지우기'),
        ),
      ],
    );
  }
}

class _BottomPanel extends ConsumerWidget {
  const _BottomPanel({
    required this.state,
    required this.controller,
    required this.onCheck,
  });

  final DictationState state;
  final DictationController controller;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final answer = state.current.answer;

    switch (state.phase) {
      case DictationPhase.writing:
        final hasInk = ref.watch(handwritingPadProvider).isNotEmpty;
        return FilledButton(
          onPressed: hasInk ? onCheck : null,
          child: const Text('확인하기'),
        );
      case DictationPhase.checking:
        return const Center(child: CircularProgressIndicator());
      case DictationPhase.selfCheck:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('정답', textAlign: TextAlign.center),
            Text(
              answer,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => controller.selfGrade(isCorrect: false),
                    child: const Text('틀렸어요'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => controller.selfGrade(isCorrect: true),
                    child: const Text('맞게 썼어요'),
                  ),
                ),
              ],
            ),
          ],
        );
      case DictationPhase.answered:
        final outcome = state.lastOutcome!;
        final color = outcome.isCorrect
            ? theme.colorScheme.primary
            : theme.colorScheme.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  outcome.isCorrect ? Icons.check_circle : Icons.cancel,
                  color: color,
                ),
                const SizedBox(width: 8),
                Text(
                  outcome.isCorrect ? '맞았어요!' : '다시 확인해 봐요',
                  style: theme.textTheme.titleLarge?.copyWith(color: color),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '정답: $answer',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (state.reading case final reading?)
              _ReadingComparison(reading: reading, answer: answer),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: controller.retry,
                    child: const Text('다시 쓰기'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: controller.next,
                    child: const Text('다음'),
                  ),
                ),
              ],
            ),
            if (state.reading != null)
              TextButton(
                onPressed: controller.flipLastVerdict,
                child: Text(
                  outcome.isCorrect ? '틀리게 썼는데 맞았다고 했어요' : '바르게 썼는데 잘못 읽었어요',
                ),
              ),
          ],
        );
      case DictationPhase.finished:
        return const SizedBox.shrink();
    }
  }
}

/// Shows both readings of the handwriting, each marked right or wrong.
class _ReadingComparison extends StatelessWidget {
  const _ReadingComparison({required this.reading, required this.answer});

  final DictationReading reading;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _row(context, '칸별로 읽기', reading.boxes),
        _row(context, '전체로 읽기', reading.whole),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String? read) {
    final scheme = Theme.of(context).colorScheme;
    final ok = read != null && sameLetters(read, answer);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('$label: ${read ?? '읽지 못했어요'}'),
        const SizedBox(width: 4),
        if (read != null)
          Icon(
            ok ? Icons.check : Icons.close,
            size: 18,
            color: ok ? scheme.primary : scheme.error,
          ),
      ],
    );
  }
}
