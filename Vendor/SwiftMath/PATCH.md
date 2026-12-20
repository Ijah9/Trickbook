# SwiftMath (vendored)

Vendored from https://github.com/mgriebling/SwiftMath at tag `1.8.1` (MIT, see `LICENSE`).

## Local patch

SwiftPM generates `Bundle.module` pointing at `Bundle.main.bundleURL`, which for a
macOS app is the `.app` root. Content at the bundle root cannot be code-signed,
so the font lookup was changed to prefer `mathFonts.bundle` in the main bundle's
`Contents/Resources`, falling back to `Bundle.module` for `swift run` and tests.

Changed files:

- `Sources/SwiftMath/MathRender/SwiftMathResources.swift` (new helper)
- `Sources/SwiftMath/MathBundle/MathFont.swift` (two lookups)
- `Sources/SwiftMath/MathRender/MTFont.swift` (font bundle)

Upstreaming this helper would make the patch unnecessary.
