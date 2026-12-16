import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let sourceURL = root.appendingPathComponent("BrandAssets/roozyad-icon-source.png")
let outputURL = root.appendingPathComponent("Roozyad/Assets.xcassets/AppIcon.appiconset/roozyad-icon.png")

guard let sourceData = try? Data(contentsOf: sourceURL),
      let source = CGImageSourceCreateWithData(sourceData as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    fatalError("Cannot open approved Roozyad icon at \(sourceURL.path)")
}
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let side = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let context = CGContext(
    data: nil,
    width: side,
    height: side,
    bitsPerComponent: 8,
    bytesPerRow: side * 4,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else {
    fatalError("Could not create opaque 1024px icon bitmap")
}
context.interpolationQuality = .high
let rect = CGRect(x: 0, y: 0, width: side, height: side)
let colors = [
    CGColor(colorSpace: colorSpace, components: [0.39, 0.13, 0.75, 1])!,
    CGColor(colorSpace: colorSpace, components: [0.22, 0.07, 0.43, 1])!
] as CFArray
let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0, 1])!
context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: side), end: CGPoint(x: side, y: 0), options: [])
context.draw(image, in: rect)

guard let output = context.makeImage(),
      let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("Could not create 1024px PNG output")
}
CGImageDestinationAddImage(destination, output, nil)
guard CGImageDestinationFinalize(destination) else {
    fatalError("Could not write 1024px app icon")
}
print("Created opaque 1024×1024 AppIcon at \(outputURL.path)")
