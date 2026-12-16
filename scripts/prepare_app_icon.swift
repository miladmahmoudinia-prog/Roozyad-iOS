import AppKit
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let sourceURL = root.appendingPathComponent("BrandAssets/roozyad-icon-source.png")
let outputURL = root.appendingPathComponent("Roozyad/Assets.xcassets/AppIcon.appiconset/roozyad-icon.png")

guard let source = NSImage(contentsOf: sourceURL) else {
    fatalError("Cannot open approved Roozyad icon at \(sourceURL.path)")
}
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let side = 1024
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: side,
    pixelsHigh: side,
    bitsPerSample: 8,
    samplesPerPixel: 3,
    hasAlpha: false,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Could not create opaque 1024px icon bitmap")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
context.imageInterpolation = .high
let rect = NSRect(x: 0, y: 0, width: side, height: side)
let background = NSGradient(colors: [
    NSColor(calibratedRed: 0.39, green: 0.13, blue: 0.75, alpha: 1),
    NSColor(calibratedRed: 0.22, green: 0.07, blue: 0.43, alpha: 1)
])!
background.draw(in: rect, angle: -45)
source.draw(in: rect, from: NSRect(origin: .zero, size: source.size), operation: .sourceOver, fraction: 1)
context.flushGraphics()
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not encode 1024px app icon")
}
try png.write(to: outputURL)
print("Created opaque 1024×1024 AppIcon at \(outputURL.path)")
