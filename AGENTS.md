# Ssugi (한글 쓰기 연습장): project playbook

This file is the handover document for anyone, human or AI agent, working on
this app. `CLAUDE.md` and `GEMINI.md` import it. Read it all before changing
code.

**Keep it current.** Every change that adds a feature, makes a decision or
finds a gotcha updates this file in the same commit: the status, the decision
log and the roadmap. A new agent must be able to continue from this file and
the code alone, without the conversation that produced them.

---

## 1. What the app is

A Flutter app (Android and iOS) for practising Korean writing. Three modes,
plus 받아쓰기 from the learner's own recordings:

| Mode | What the learner does | Graded on |
|---|---|---|
| **받아쓰기** (dictation) | Hears a word (text-to-speech), writes it by hand on the screen | Handwriting recognition (Google ML Kit Digital Ink, Korean), syllable by syllable |
| **내 녹음으로 받아쓰기** | Records anything (a parent's voice, a song from a speaker); the app works out the text and asks for its words one at a time | Same as 받아쓰기; the answer key comes from speech recognition or is typed |
| **띄어쓰기** (spacing) | Sees a sentence with its spaces removed, taps between letters to place spaces | Exact space positions, with an explanation |
| **문법** (grammar) | Fill-in-the-blank, multiple choice: 맞춤법, 조사, 높임말, 시제 | The chosen answer, with an explanation |

Owner: the repository owner (kai21081 on GitHub). Target: a working version by
Sunday 2026-12-20.

## 2. Status

Last updated: 2026-12-18.

**Working and checked on the owner's iPhone**
- Text-to-speech in Korean (after the audio-session fix).
- 받아쓰기 handwriting recognition: whole-word and box-by-box readings shown
  side by side; misspellings such as 시게 and 니무 are caught.

**Working in tests, not yet re-checked on a device**
- Recognizer-guided syllable split and the "no lone 자음/모음" rule (built
  after the last device test). Tests from the owner's real writing pass.
- Live grid using the same split as grading.

**Built 2026-12-18, never run on a device (check first)**
- 내 녹음으로 받아쓰기: recording, Apple speech recognition (Swift channel
  in `ios/Runner/AppDelegate.swift`, never compiled: no Xcode in the cloud
  session), playback, and that text-to-speech still uses the speaker after
  a recording (the recorder switches the iOS audio session to
  play-and-record).

**Never run on a device**
- Android: the owner's Android SDK needs API 36 and licences accepted.
- 띄어쓰기 and 문법 screens were only checked in widget tests and on iOS
  in passing.

## 3. Product decisions (do not undo without asking the owner)

1. **받아쓰기 is words only.** No sentences; spacing is learned by reading in
   띄어쓰기. Levels: 기초 낱말, 받침 낱말.
2. **Handwriting is the point of 받아쓰기.** Do not make the keyboard the
   default. A keyboard belongs in the typing game (roadmap).
3. **Grade only the recognizer's top guess.** Lower-ranked guesses are often
   the dictionary word the learner meant (시게 → 시계), which hides mistakes.
4. **The box-by-box reading decides the verdict**; the whole-word reading is
   shown for comparison. Whole-word recognition autocorrects towards real
   words (니무 → 나무).
5. **The learner can flip a verdict either way** ("바르게 썼는데 잘못
   읽었어요" / "틀리게 썼는데 맞았다고 했어요"), since recognition can err
   in both directions.
6. **Low anxiety.** No punishing timers in the learning modes. Prefer
   reviewing mistakes over streaks (a streak creates its own pressure).
7. **Original designs only.** The planned falling-words game is our own
   design, not a copy of an existing game (for example 한컴타자연습's
   산성비): own name, look and words.
8. **Content must be correct standard Korean** (표준어, 한글 맞춤법). When
   unsure, ask the owner, who is a native speaker.

## 4. Korean rules the code relies on

- A syllable block always starts with a consonant (ㅇ when silent). **A
  syllable box must never be a lone 자음 or 모음.** Enforced in
  `columnClusters` (a tall, narrow column joins its left neighbour) and in
  `readSyllables` (a box that reads as a single letter is ruled out).
- Vertical vowels (ㅣ ㅏ ㅓ ㅐ ㅔ …) sit to the right of the consonant, so
  inside one syllable there can be a horizontal gap as wide as the gap between
  syllables (the ㅇ|ㅣ of 이). Gaps alone cannot split syllables; the
  recognizer decides.
- Grading of 받아쓰기 ignores spaces and punctuation (`sameLetters`).

## 5. Architecture

Riverpod 3 (`flutter_riverpod` 3.x), **no code generation**. Material comes
from the `material_ui` package (Flutter 3.50 split it out): import
`package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.

```
lib/
  main.dart                         ProviderScope + app
  src/app/app.dart                  MaterialApp, theme
  src/common/                       text_normalizer, random_provider,
                                    session_progress (QuestionOutcome),
                                    widgets/ (session summary, voice warning)
  src/services/                     device services behind interfaces
    tts_service.dart                TtsService ← flutter_tts
    handwriting_recognizer.dart     HandwritingRecognizer ← ML Kit; InkStroke
    voice_recorder.dart             VoiceRecorder ← record (m4a, max 60 s)
    clip_player.dart                ClipPlayer ← just_audio (normal, 0.7×)
    speech_transcriber.dart         SpeechTranscriber ← `ssugi/speech` channel
                                    (iOS SFSpeechRecognizer; null elsewhere)
  src/features/<feature>/
    domain/                         plain models and pure logic
    data/                           repositories with the question banks
    application/                    use-case logic that needs services
    presentation/                   Notifier controllers + widgets
```

Rules:
- One `Notifier` per screen holds session state; widgets only watch state and
  call controller methods.
- Devices and randomness are providers (`ttsServiceProvider`,
  `handwritingRecognizerProvider`, `clipPlayerProvider`,
  `voiceRecorderProvider`, `speechTranscriberProvider`,
  `recordingStoreProvider`, `randomProvider`) so tests override them
  with fakes from `test/helpers/fakes.dart`.
- Family providers take their argument through the notifier's constructor
  (Riverpod 3 style), e.g. `DictationController(this.source)`. Family
  arguments need value equality (`LevelSource`, `RecordingSource` define
  `==`).
- Content lives in the repositories (`*_repository.dart`). The README says
  how to add words, sentences and questions.

## 6. The 받아쓰기 handwriting pipeline

1. `HandwritingPad` records strokes (`InkStroke` = points with x, y, time) in
   `handwritingPadProvider`.
2. `columnClusters` (domain/syllable_segmenter.dart) groups strokes into
   columns: overlap of at least half the narrower width; tall narrow columns
   (vertical vowels) join the column on their left.
3. `readSyllables` (application/syllable_reader.dart) reads every run of up to
   4 neighbouring columns with ML Kit and picks the split where most boxes are
   one complete Hangul syllable (가–힣); single-letter boxes are ruled out.
4. `DictationController.check` also reads the whole word, stores both in
   `DictationReading`, and grades `reading.graded` (box-by-box first).
5. `SyllableGrid` shows the split: a quick gap-based split
   (`quickSyllableBoxesProvider`) while the recognizer-guided one
   (`syllableBoxesProvider`, 300 ms after the pen rests) is computed, then the
   split actually used once checked.

Logs (debug builds, terminal of `flutter run`):
- `[ink] …`: model download, recognition candidates, whole vs boxes.
- `[ink-sample] {json}`: the exact strokes of each checked writing, in the
  fixture format. Use these to add test cases (section 8).

## 6b. 받아쓰기 from recordings

- `features/recordings/`: `Recording` (id, audio path, text, transcribing),
  `FileRecordingStore` (app documents folder `recordings/`: `<id>.m4a` and
  `recordings.json`; only file names stored, as the folder moves between
  installs), `RecordingsController` (AsyncNotifier: add → transcribe, setText,
  delete), `RecorderController` (start/stop microphone, 60 s limit),
  `RecordingsScreen`.
- Text: Apple speech recognition (`ko-KR`, on the device when supported,
  else Apple's servers). When it fails, or on Android, the learner types it
  ("적기"). The list hides the text (shows "낱말 N개") so words are not seen
  before writing; "글자 보기·고치기" shows and corrects it.
- Words: `practiceWords` takes each whole 어절 (사과를, 먹었어요), Hangul only
  (words with digits or Latin letters are skipped: 3 vs 셋), no repeats.
- `DictationSource`: `LevelSource(level)` or `RecordingSource(id?)` (null =
  all recordings). `itemsFromRecordings` makes one `DictationItem` per word:
  듣기 reads the word by text-to-speech; 문장으로 듣기 plays the recording
  (`contextAudioPath`). A one-word recording is played as the word itself
  (`audioPath`).

## 7. Setup and running

- Flutter **3.50+** (Dart 3.14). `flutter pub get`, `flutter run`.
- iOS: deployment target 15.0. The ML Kit resource bundle
  (`ios/Runner/MLKitDigitalInkRecognition_resource.bundle`) is committed and
  in Copy Bundle Resources; linker flags `-ObjC -all_load` are set. Plugins use
  both CocoaPods and Swift Package Manager; commit `Podfile.lock` and both
  `Package.resolved` files.
- Android: SDK versions come from Flutter's defaults; the INTERNET
  permission and the TTS_SERVICE query are in the manifest.
- First use of 받아쓰기 downloads the Korean model (about 13 MB), so the
  device needs internet once.
- Permissions: iOS `NSMicrophoneUsageDescription` and
  `NSSpeechRecognitionUsageDescription` in Info.plist; Android `RECORD_AUDIO`.
- Quit Xcode before `git pull`; otherwise Xcode asks "modified by another
  application". Answer "Use Version on Disk".

## 8. Testing

- Before every push: `dart format lib test`, `flutter analyze` (no issues),
  `flutter test` (all pass).
- ML Kit and text-to-speech cannot run in unit tests; tests use the fakes.
  Real recognition is only checked on a device.
- `test/handwriting_fixtures_test.dart` replays the owner's real writing from
  `test/fixtures/handwriting/*.json` with a perfect fake recognizer and checks
  the split and reading. Current samples were rebuilt from screenshots
  (approximate strokes). To add an exact one: copy an `[ink-sample]` line into
  a new JSON file, then add `written` and `syllableOfStroke` (see the README
  in that folder).

## 9. Working agreement

- Work on `main` and push after each finished change (the owner's choice so
  far). Commit messages explain why, not only what.
- Update this file in the same commit (status, decisions, roadmap, gotchas).
- Keep the Riverpod layering; do not add packages for a few lines of code.
- Do not put AI model names in commits or code.
- Ask the owner before changing a product decision in section 3.

## 10. Gotchas

- `Override` (for `ProviderScope`/`ProviderContainer` overrides) is imported
  from `package:flutter_riverpod/misc.dart` in Riverpod 3.
- Riverpod 3 retries failing providers automatically. `handwritingReadyProvider`
  and `syllableBoxesProvider` set `retry: (_, _) => null` so failures show at
  once.
- ML Kit's `Ink` class clashes with Material's `Ink` widget: the recognizer
  imports ML Kit with the prefix `mlkit`.
- iOS text-to-speech is muted by the silent switch unless the audio session is
  `playback` (set in `FlutterTtsService`). Without a Korean voice, flutter_tts
  keeps the English voice and says nothing for Hangul; the app shows a
  warning card.
- `flutter_tts` with `awaitSpeakCompletion(true)` left earlier calls pending
  after `stop()`; it is not used.
- In widget tests use a phone-sized view (see `test/app_test.dart`); bottom
  sheets do not fit in the default 800×600.
- The Swift speech channel lives in `AppDelegate.swift` (no new Xcode file,
  so project.pbxproj did not need editing). Cloud sessions cannot compile
  Swift; build errors there show up only on the owner's Mac.
- Timers in providers must be cancellable (`Timer` + `ref.onDispose`), or
  widget tests fail with "A Timer is still pending".

## 11. Roadmap

For the Sunday version, in a suggested order (the owner picks):

1. **Falling-words typing game** (our own design). Words from the app's lists
   fall; type a word and press Enter or space to clear it. Check only the final
   string after 한글 composing ends; autocorrect and suggestions off. Gentle
   speed, accuracy-based points, no harsh game over (consider a relaxed mode).
   **Rescue words**, coloured differently, trigger help when typed: e.g. 바람
   (push words up), 얼음 (freeze), 지우개 (remove the lowest word), 천천히
   (half speed). Idea: rescue words are tricky spellings, so help rewards
   accuracy. Open: store a rescue for later or trigger at once; spawn more
   often when the screen is crowded. Game logic in a Riverpod controller,
   testable without a device.
2. **Sound-shift 받아쓰기 level**: 국물, 신라, 굳이, 맏이, 해돋이, 같이,
   꽃잎…
3. **A reason per 띄어쓰기 mistake**: tag each space with its rule (조사,
   의존 명사, 단위 명사, 보조 용언…).
4. **Phrase-by-phrase replay** in 띄어쓰기 (per 어절, using `TtsService`).
5. **Review rounds for wrong words** (needs local storage).
6. **On-device ML Kit test**: an integration test that replays saved writings
   through the real recognizer on the iPhone.

**Recordings, later ideas:** import an audio file instead of recording;
Android transcription (Android 13+ can recognise from a file; or on-device
Whisper); for songs, tap-along line timing if speech recognition fails on
singing. Not allowed: capturing another app's sound or downloading from
YouTube.

Later or optional: a calm weekly practice counter; a keyboard toggle is **not**
planned for 받아쓰기 (decision 2).

## 12. Decision log

| Date | Decision |
|---|---|
| 2026-12-16 | Riverpod architecture, feature folders, services behind providers. |
| 2026-12-16 | App name "Ssugi" on the home screen icon; in-app title 한글 쓰기 연습장. |
| 2026-12-16 | iOS TTS uses the playback audio session; warn when no Korean voice. |
| 2026-12-16 | ML Kit resource bundle committed for iOS (SwiftPM does not copy it). |
| 2026-12-16 | Grade only the top recognition guess. |
| 2026-12-16 | Read whole word and syllable boxes side by side; boxes decide. |
| 2026-12-16 | Never a lone 자음 or 모음 in a box (owner's rule). |
| 2026-12-17 | Recognizer-guided split for grading and the live grid; owner's writing as test fixtures. |
| 2026-12-17 | 받아쓰기 is words only; spacing learned in 띄어쓰기. |
| 2026-12-17 | Keyboard stays out of 받아쓰기; typing gets its own game with rescue words. |
| 2026-12-18 | This playbook (AGENTS.md) is the handover document, updated with every change. |
| 2026-12-18 | 받아쓰기 from own recordings: the app works out the text (speech recognition, correctable), serves each 어절 by text-to-speech, and 문장으로 듣기 plays the recording. No audio cutting. Recordings stay on the device. |
