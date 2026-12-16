# Handwriting samples

Real handwriting from the 받아쓰기 screen, used by
`test/handwriting_fixtures_test.dart` to check how writing is split into
syllable boxes.

Each file has:

- `answer` – the word the app asked for.
- `written` – what was actually written (may be misspelled on purpose).
- `syllableOfStroke` – for each stroke, which syllable of `written` it
  belongs to (0 = first).
- `strokes` – lists of `[x, y, t]` points, in logical pixels and
  milliseconds.

The current four (하늘, 시게, 니무, 고양이) were **rebuilt from
screenshots**: the ink was thinned to 1-pixel lines and cut where lines
cross. Their shapes match the writing, but stroke order and timing are made
up, and a line that crosses another is split in two.

## Adding an exact sample

In a debug build (`flutter run`), every check prints a line starting with
`[ink-sample]` with the exact strokes. Save its JSON as a new file here, then
add `written` and `syllableOfStroke` (one number per stroke).
