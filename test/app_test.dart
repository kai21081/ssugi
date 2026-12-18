import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ssugi/src/app/app.dart';
import 'package:ssugi/src/features/dictation/presentation/handwriting_pad.dart';

import 'helpers/fakes.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    FakeTts? tts,
    FakeTranscriber? transcriber,
  }) async {
    // A phone-sized screen.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakeOverrides(tts: tts, transcriber: transcriber),
        child: const KoreanPracticeApp(),
      ),
    );
  }

  testWidgets('home shows the three practices', (tester) async {
    await pumpApp(tester);
    expect(find.text('받아쓰기'), findsOneWidget);
    expect(find.text('띄어쓰기'), findsOneWidget);
    expect(find.text('문법'), findsOneWidget);
  });

  testWidgets('spacing: tap gaps and check', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('띄어쓰기'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('gap-0')));
    await tester.pump();
    await tester.tap(find.text('확인하기'));
    await tester.pump();

    expect(find.textContaining('다음'), findsOneWidget);
  });

  testWidgets('grammar: pick a category and answer', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('문법'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('높임말'));
    await tester.pumpAndSettle();

    expect(find.text('빈칸에 알맞은 말을 고르세요.'), findsOneWidget);
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pump();
    expect(find.textContaining(RegExp('맞았어요|아쉬워요')), findsOneWidget);
  });

  testWidgets('dictation: write, check, and see the verdict', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('받아쓰기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('기초 낱말'));
    await tester.pumpAndSettle();

    expect(find.text('듣기'), findsOneWidget);
    await tester.drag(find.byType(HandwritingPad), const Offset(80, 20));
    await tester.pump();
    expect(find.byKey(const ValueKey('syllable-box-0')), findsOneWidget);
    await tester.tap(find.text('확인하기'));
    await tester.pumpAndSettle();

    // The fake recognizer reads nothing, so the learner checks by eye.
    expect(find.text('맞게 썼어요'), findsOneWidget);
  });

  testWidgets('warns when the device has no Korean voice', (tester) async {
    await pumpApp(tester, tts: FakeTts(hasKorean: false));
    await tester.tap(find.text('띄어쓰기'));
    await tester.pumpAndSettle();
    expect(find.text('이 기기에 한국어 음성이 없어요.'), findsOneWidget);
  });

  testWidgets('no warning when a Korean voice exists', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('띄어쓰기'));
    await tester.pumpAndSettle();
    expect(find.text('이 기기에 한국어 음성이 없어요.'), findsNothing);
  });

  testWidgets('recordings: record, then practise its words', (tester) async {
    await pumpApp(tester, transcriber: FakeTranscriber()..heard = '나비가 날아요');
    await tester.tap(find.text('내 녹음으로 받아쓰기'));
    await tester.pumpAndSettle();
    expect(find.text('아직 녹음이 없어요.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('start-recording')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('stop-recording')));
    await tester.pumpAndSettle();

    // The text stays hidden; only how many words it has.
    expect(find.text('낱말 2개'), findsOneWidget);
    expect(find.textContaining('나비가'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, '받아쓰기'));
    await tester.pumpAndSettle();
    expect(find.text('받아쓰기 · 내 녹음'), findsOneWidget);
    expect(find.text('문장으로 듣기'), findsOneWidget);
  });
}
