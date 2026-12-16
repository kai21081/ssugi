import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/tts_service.dart';

/// Explains how to install a Korean voice when the device has none.
class KoreanVoiceWarning extends ConsumerWidget {
  const KoreanVoiceWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(koreanVoiceReadyProvider);
    if (ready case AsyncData(value: true) || AsyncLoading()) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final howTo = defaultTargetPlatform == TargetPlatform.iOS
        ? '설정 › 손쉬운 사용 › 읽기 및 말하기 › 음성 › 한국어에서 음성을 내려받으세요.'
        : '설정 › 텍스트 음성 변환 › Google 음성 엔진 › 음성 데이터 설치에서 한국어를 내려받으세요.';
    return Card(
      color: scheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.volume_off, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '이 기기에 한국어 음성이 없어요.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(howTo, style: TextStyle(color: scheme.onErrorContainer)),
                  TextButton(
                    onPressed: () => ref.invalidate(koreanVoiceReadyProvider),
                    child: const Text('다시 확인'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
