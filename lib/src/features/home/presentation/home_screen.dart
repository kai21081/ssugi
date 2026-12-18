import 'package:material_ui/material_ui.dart';

import '../../dictation/domain/dictation_item.dart';
import '../../dictation/presentation/dictation_screen.dart';
import '../../grammar/domain/grammar_question.dart';
import '../../grammar/presentation/grammar_screen.dart';
import '../../recordings/presentation/recordings_screen.dart';
import '../../spacing/presentation/spacing_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _pickDictationLevel(BuildContext context) async {
    final picked = await _pick<DictationLevel>(
      context,
      title: '받아쓰기 단계',
      options: [
        for (final l in DictationLevel.values) (l, l.label, l.description),
      ],
    );
    if (picked != null && context.mounted) {
      _push(context, DictationScreen(source: LevelSource(picked.value)));
    }
  }

  Future<void> _pickGrammarCategory(BuildContext context) async {
    final picked = await _pick<GrammarCategory?>(
      context,
      title: '문법 연습',
      options: [
        (null, '모두 섞어서', '모든 문제에서 골고루'),
        for (final c in GrammarCategory.values) (c, c.label, c.description),
      ],
    );
    if (picked != null && context.mounted) {
      _push(context, GrammarScreen(category: picked.value));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('한글 쓰기 연습장')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _MenuCard(
              icon: Icons.edit,
              title: '받아쓰기',
              subtitle: '낱말을 듣고 화면에 직접 써 보세요.',
              onTap: () => _pickDictationLevel(context),
            ),
            _MenuCard(
              icon: Icons.mic,
              title: '내 녹음으로 받아쓰기',
              subtitle: '녹음한 말이나 노래에서 낱말을 골라 받아써요.',
              onTap: () => _push(context, const RecordingsScreen()),
            ),
            _MenuCard(
              icon: Icons.space_bar,
              title: '띄어쓰기',
              subtitle: '붙어 있는 문장에서 띄어 쓸 곳을 찾아요.',
              onTap: () => _push(context, const SpacingScreen()),
            ),
            _MenuCard(
              icon: Icons.menu_book,
              title: '문법',
              subtitle: '맞춤법, 조사, 높임말, 시제를 연습해요.',
              onTap: () => _pickGrammarCategory(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps the picked value so that a null option ("all") can be told apart
/// from dismissing the sheet.
class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

Future<_Picked<T>?> _pick<T>(
  BuildContext context, {
  required String title,
  required List<(T, String, String)> options,
}) {
  return showModalBottomSheet<_Picked<T>>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final (value, label, description) in options)
            ListTile(
              title: Text(label),
              subtitle: Text(description),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pop(_Picked(value)),
            ),
        ],
      ),
    ),
  );
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(subtitle),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
