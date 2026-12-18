import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../services/clip_player.dart';
import '../../dictation/domain/dictation_item.dart';
import '../../dictation/presentation/dictation_screen.dart';
import '../application/recordings_controller.dart';
import '../domain/recording.dart';
import 'recorder_controller.dart';

/// Record a word, a sentence or a bit of a song, then practise writing its
/// words.
class RecordingsScreen extends ConsumerWidget {
  const RecordingsScreen({super.key});

  void _practise(BuildContext context, DictationSource source) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DictationScreen(source: source)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordings = ref.watch(recordingsProvider);
    final anyWords = recordings.value?.any((r) => r.words.isNotEmpty) ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('내 녹음')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                '낱말이나 문장을 녹음하면 무슨 말인지 알아낸 뒤, 그 안의 낱말로 '
                '받아쓰기를 해요. 노래는 다른 기기나 스피커로 틀어 놓고 녹음해요.',
              ),
            ),
            const _RecordButton(),
            if (anyWords)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: () => _practise(context, const RecordingSource()),
                  icon: const Icon(Icons.edit),
                  label: const Text('모든 녹음으로 받아쓰기'),
                ),
              ),
            const Divider(height: 24),
            Expanded(
              child: switch (recordings) {
                AsyncData(:final value) when value.isEmpty => const Center(
                  child: Text('아직 녹음이 없어요.'),
                ),
                AsyncData(:final value) => ListView.builder(
                  itemCount: value.length,
                  itemBuilder: (context, i) => _RecordingTile(
                    recording: value[i],
                    onPractise: () =>
                        _practise(context, RecordingSource(value[i].id)),
                  ),
                ),
                AsyncError(:final error) => Center(
                  child: Text('녹음을 불러오지 못했어요. ($error)'),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordButton extends ConsumerWidget {
  const _RecordButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recorderProvider);
    final controller = ref.read(recorderProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: state.isRecording
                ? FilledButton.icon(
                    key: const ValueKey('stop-recording'),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    ),
                    onPressed: controller.stop,
                    icon: const Icon(Icons.stop),
                    label: _Elapsed(since: state.startedAt!),
                  )
                : FilledButton.icon(
                    key: const ValueKey('start-recording'),
                    onPressed: controller.start,
                    icon: const Icon(Icons.mic),
                    label: const Text('녹음하기'),
                  ),
          ),
          if (state.error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error, style: TextStyle(color: scheme.error)),
            ),
        ],
      ),
    );
  }
}

/// "멈추기 0:07", counting up while recording.
class _Elapsed extends StatefulWidget {
  const _Elapsed({required this.since});

  final DateTime since;

  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = DateTime.now().difference(widget.since).inSeconds;
    final max = RecorderController.maxLength.inSeconds;
    String clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
    return Text('멈추기 ${clock(seconds)} / ${clock(max)}');
  }
}

class _RecordingTile extends ConsumerWidget {
  const _RecordingTile({required this.recording, required this.onPractise});

  final Recording recording;
  final VoidCallback onPractise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = recording.words;
    final time = recording.createdAt;
    final date =
        '${time.month}월 ${time.day}일 ${time.hour}:'
        '${time.minute.toString().padLeft(2, '0')}';

    // The text stays hidden here, so the words are not seen before they
    // are written. 글자 보기·고치기 shows it.
    final String status;
    if (recording.transcribing) {
      status = '무슨 말인지 듣고 있어요…';
    } else if (recording.text == null) {
      status = '무슨 말인지 알아듣지 못했어요. 적어 주세요.';
    } else if (words.isEmpty) {
      status = '받아쓰기할 한글 낱말이 없어요.';
    } else {
      status = '낱말 ${words.length}개';
    }

    return ListTile(
      leading: IconButton(
        tooltip: '듣기',
        icon: const Icon(Icons.play_arrow),
        onPressed: () => ref.read(clipPlayerProvider).play(recording.path),
      ),
      title: Text(status),
      subtitle: Text(date),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (recording.transcribing)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (words.isNotEmpty)
            FilledButton.tonal(onPressed: onPractise, child: const Text('받아쓰기'))
          else
            TextButton(
              onPressed: () => _editText(context, ref),
              child: const Text('적기'),
            ),
          PopupMenuButton<String>(
            onSelected: (choice) => switch (choice) {
              'edit' => _editText(context, ref),
              'delete' => _delete(context, ref),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('글자 보기·고치기')),
              PopupMenuItem(value: 'delete', child: Text('지우기')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editText(BuildContext context, WidgetRef ref) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _EditTextDialog(initial: recording.text ?? ''),
    );
    if (text != null) {
      await ref.read(recordingsProvider.notifier).setText(recording.id, text);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이 녹음을 지울까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('그대로 두기'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(recordingsProvider.notifier).delete(recording.id);
    }
  }
}

class _EditTextDialog extends StatefulWidget {
  const _EditTextDialog({required this.initial});

  final String initial;

  @override
  State<_EditTextDialog> createState() => _EditTextDialogState();
}

class _EditTextDialogState extends State<_EditTextDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('녹음한 말'),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLines: null,
        decoration: const InputDecoration(hintText: '녹음에서 들리는 말을 그대로 적어요'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _text.text),
          child: const Text('저장'),
        ),
      ],
    );
  }
}
