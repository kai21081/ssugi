# Ssugi (한글 쓰기 연습장)

A small Flutter app for practising Korean writing:

- **받아쓰기 (dictation)** – the app reads a word aloud
  (text-to-speech). You write it with your finger on the screen and the app
  checks your handwriting with on-device recognition (Google ML Kit Digital
  Ink, Korean model). Two levels: 기초 낱말 and 받침 낱말. 받아쓰기 is words only; spacing is
  practised by reading sentences in 띄어쓰기.
- **내 녹음으로 받아쓰기** – record anything (a parent saying words, a song
  playing from a speaker). On iOS the app works out what was said with
  Apple's speech recognition (or you type it), then asks for its words one at
  a time; 문장으로 듣기 plays your recording. Recordings stay on the phone.
- **띄어쓰기 (spacing)** – a sentence is shown with all spaces removed. Tap
  between letters to mark where the spaces go, then check. Missing and extra
  spaces are marked, with a short explanation of the rule.
- **문법 (grammar)** – fill-in-the-blank questions on confusing spellings
  (되/돼, 안/않, 맞히다/맞추다 …), particles, honorifics, and tense.

For decisions, status, roadmap and handover notes see [AGENTS.md](AGENTS.md).

## Architecture

State is managed with [Riverpod 3](https://riverpod.dev) (`flutter_riverpod`,
no code generation). Code is organised by feature, each split into layers:

```
lib/
  main.dart                       ProviderScope + app
  src/
    app/                          MaterialApp and theme
    common/                       shared helpers and widgets (result screen)
    services/                     device services behind interfaces
      tts_service.dart            TtsService  ← flutter_tts
      handwriting_recognizer.dart HandwritingRecognizer ← ML Kit
    features/
      home/presentation/
      dictation/
        domain/                   DictationItem, DictationLevel
        data/                     DictationRepository (word lists)
        presentation/             DictationController (Notifier), screen, pad
      spacing/   domain/ data/ presentation/
      grammar/   domain/ data/ presentation/
```

- **domain** – plain immutable models.
- **data** – repositories that provide the question banks, exposed as
  `Provider`s so they can be replaced (for example by a remote source later).
- **presentation** – a `Notifier` per screen holds the session state
  (current question, answers, score); widgets only watch state and call
  controller methods.
- Device services (`ttsServiceProvider`, `handwritingRecognizerProvider`,
  `randomProvider`) are providers too, so tests override them with fakes.

## Running

```bash
flutter pub get
flutter run
```

```bash
flutter test
```

### Handwriting recognition

Recognition runs on Android and iOS only. The Korean model is
downloaded the first time the dictation screen opens, so the device needs a
network connection once. While it downloads, or on a device where it is not
available, the app shows the answer and lets the learner mark their own
writing. Recognition can misread neat handwriting, so the result screen also
has a "바르게 썼는데 잘못 읽었어요" button to overrule it.

**iOS:** the ML Kit plugin ships through Swift Package Manager, which does
not copy ML Kit's resource bundle into the app. The bundle
(`ios/Runner/MLKitDigitalInkRecognition_resource.bundle`, the catalog ML Kit
uses to find and download the Korean model) is therefore committed and added
to the Runner target's *Copy Bundle Resources*. It comes from the
[d-date/google-mlkit-swiftpm 9.0.3 release](https://github.com/d-date/google-mlkit-swiftpm/releases/tag/9.0.3);
replace it if the ML Kit version changes. The `-ObjC -all_load` linker flags
ML Kit needs are also set in the Xcode project.

## Adding questions

Edit the lists in:

- `lib/src/features/dictation/data/dictation_repository.dart`
- `lib/src/features/spacing/data/spacing_repository.dart` (write the
  correctly spaced sentence; the app removes the spaces itself)
- `lib/src/features/grammar/data/grammar_repository.dart` (mark the blank
  with `___`)
