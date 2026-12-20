# Trickbook

An offline, open-source macOS library for math tricks: store them, read worked examples and tutorials, and drill them with spaced repetition.

Native SwiftUI, no Xcode project, no network access, no tracking.

## Features

- **Library** of 100 seed tricks across 18 categories (mental arithmetic, squares, number theory, algebra, geometry, trigonometry, probability, calculus, linear algebra, statistics, contest math, Vedic math, calculator/digit tricks, recreational, finance, memory, logic, science).
- **Rich detail view** with LaTeX-rendered statements, worked examples, step-by-step tutorials, pitfalls, and related tricks.
- **Capture** your own tricks with a full editor (examples, tutorial steps, tags, difficulty, source).
- **Search** across titles, tags, statements, examples, and tutorials.
- **Practice** with generated drills, flashcard review, and SM-2 spaced repetition (Again / Hard / Good / Easy).
- **Collections** for named notebooks (e.g. "Interview prep"), plus favorites and smart lists.
- **Statistics** with review history, streaks, recall rate, a 7-day due forecast, and category mastery.
- **Import / export** JSON content packs; the seed corpus restores on demand.
- **Share**: copy or export a trick as Markdown, or export the whole library.
- **Local-first**: everything lives in `~/Library/Application Support/Trickbook/`.

## Build

Requires macOS 14+ and Swift 5.9+ (Command Line Tools are enough).

```sh
swift run TrickbookCheck   # core checks, including seed content validation
./build.sh                  # assembles dist/Trickbook.app (ad-hoc signed)
open dist/Trickbook.app
```

For development: `swift run Trickbook`.

## Content format

Tricks are plain JSON (see `Sources/TrickCore/Seed/`):

```json
{
  "id": "mult-by-11",
  "title": "Multiply by 11",
  "category": "mental-arithmetic",
  "difficulty": 1,
  "tags": ["multiplication"],
  "statement": "Keep the outer digits and add neighbours: $87 \\times 11 = 957$.",
  "examples": [{ "prompt": "43 \\times 11", "work": "4 \\mid 7 \\mid 3", "answer": "473" }],
  "tutorial": [{ "title": "Why it works", "body": "$11N = 10N + N$." }],
  "practice": { "generator": "mult11" }
}
```

Math is LaTeX between `$…$` (inline) or `$$…$$` (display). Categories are open-ended strings; unknown ones get a sensible default label.

## Project layout

```
Sources/TrickCore/     models, search, SM-2 scheduler, practice generators, seed JSON
Sources/TrickbookApp/  SwiftUI app (store, views, native LaTeX rendering)
Sources/TrickbookCheck/ headless checks for the core
Support/Info.plist     app bundle metadata
build.sh               swift build → Trickbook.app → ad-hoc codesign
```

## License

- Code: MIT (see `LICENSE`).
- Seed content: CC BY-SA 4.0.

SwiftMath (MIT) is used for native LaTeX rendering. It is vendored in
`Vendor/SwiftMath` with a small resource-lookup patch (see
`Vendor/SwiftMath/PATCH.md`) so the assembled app bundle stays code-signable.
