# Contributing to Trickbook

Thanks for helping! Content contributions are as welcome as code.

## Build and check

```sh
swift build
swift run TrickbookCheck   # must pass before a PR
./build.sh                 # optional: assemble Trickbook.app
```

Requires macOS 14+ and Swift 5.9+ (Command Line Tools are enough).

## Adding a trick

Seed tricks live in `Sources/TrickCore/Seed/*.json` as an array of objects:

```json
{
  "id": "unique-kebab-case-id",
  "title": "Short imperative title",
  "category": "mental-arithmetic",
  "difficulty": 1,
  "tags": ["multiplication", "digits"],
  "statement": "What the trick says, with math in $…$.",
  "examples": [
    { "prompt": "43 \\times 11", "work": "4 \\mid 7 \\mid 3", "answer": "473" }
  ],
  "tutorial": [
    { "title": "Why it works", "body": "A real derivation, not hand-waving." }
  ],
  "pitfalls": ["Edge cases worth warning about"],
  "related": ["another-existing-id"],
  "practice": { "generator": "mult11" }
}
```

Guidelines:

- Wrap math in `$…$` (inline) or `$$…$$` (display). A string that is entirely LaTeX also renders as math, but delimiters are preferred when prose and math mix.
- `id` must be unique and stable; `related` ids must exist.
- Prefer one clear example over three vague ones, and always explain *why* the trick works.
- Attribute traditional sources (Vedic, Trachtenberg, contest folklore) in `source` without claiming invention.
- `practice.generator` must be one of the names in `PracticeRegistry.ordered`.

Then run `swift run TrickbookCheck`: it validates ids, categories, delimiters, cross-references, and generator names.

## Adding a practice generator

1. Add a function in `Sources/TrickCore/Practice.swift` returning a `PracticeProblem` (prompt, answer, steps, hint).
2. Register its name in `PracticeRegistry.ordered` and the `switch` in `problem(generator:…)`.
3. Use `Int.random(in:using:)` with the supplied RNG so drills stay deterministic.
4. Add a check in `Sources/TrickbookCheck/main.swift` if it has a verifiable numeric answer.

## Code style

- Swift 5 language mode, no new dependencies unless discussed (SwiftMath is vendored in `Vendor/SwiftMath`).
- Keep `TrickCore` free of UI imports; put views in `TrickbookApp`.
- Every behavior change should come with a check in `TrickbookCheck`.

## Licensing

By contributing you agree that code is licensed under MIT and content under CC BY-SA 4.0.
