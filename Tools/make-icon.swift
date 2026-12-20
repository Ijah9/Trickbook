// Renders Assets/AppIcon.iconset and converts it to Assets/AppIcon.icns.
// Usage: swift Tools/make-icon.swift   (from the package root)
import AppKit
import Foundation

let sizes: [(base: Int, scale: Int)] = [
    (16, 1), (16, 2), (32, 1), (32, 2),
    (128, 1), (128, 2), (256, 1), (256, 2),
    (512, 1), (512, 2),
]

let iconset = URL(fileURLWithPath: "Assets/AppIcon.iconset", isDirectory: true)
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

func render(pixels: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let size = CGFloat(pixels)
    let inset = size * 0.07
    let rect = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
    let path = NSBezierPath(roundedRect: rect, xRadius: size * 0.22, yRadius: size * 0.22)

    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.24, green: 0.15, blue: 0.52, alpha: 1),
        NSColor(calibratedRed: 0.04, green: 0.52, blue: 0.58, alpha: 1),
    ])
    gradient?.draw(in: path, angle: -55)

    let glyph = "∑" as NSString
    let font = NSFont.systemFont(ofSize: size * 0.48, weight: .semibold)
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor.white.withAlphaComponent(0.95),
    ]
    let textSize = glyph.size(withAttributes: attributes)
    glyph.draw(
        at: NSPoint(x: (size - textSize.width) / 2, y: (size - textSize.height) / 2),
        withAttributes: attributes
    )

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for (base, scale) in sizes {
    let pixels = base * scale
    let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
    guard let data = render(pixels: pixels) else {
        fatalError("Could not render \(name)")
    }
    try data.write(to: iconset.appendingPathComponent(name))
}

let output = URL(fileURLWithPath: "Assets/AppIcon.icns")
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try process.run()
process.waitUntilExit()
guard process.terminationStatus == 0 else {
    fatalError("iconutil failed with status \(process.terminationStatus)")
}
print("Wrote \(output.path)")
