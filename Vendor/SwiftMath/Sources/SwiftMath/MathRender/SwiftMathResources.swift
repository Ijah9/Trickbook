import Foundation

/// Trickbook patch to SwiftMath.
///
/// SwiftPM generates `Bundle.module` pointing at `Bundle.main.bundleURL`,
/// which for a macOS app is the `.app` root. Content at the bundle root
/// cannot be code-signed, so inside the app we prefer `mathFonts.bundle`
/// copied into `Contents/Resources`. In development (`swift run`, tests)
/// the main bundle has no such resource, so we fall back to `Bundle.module`.
enum SwiftMathResources {
    static var mathFontsBundleURL: URL? {
        if let url = Bundle.main.url(forResource: "mathFonts", withExtension: "bundle") {
            return url
        }
        return Bundle.module.url(forResource: "mathFonts", withExtension: "bundle")
    }
}
