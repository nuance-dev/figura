import AppKit
import ImageIO

// Run on macOS without launching Figura or using a personal image.
@main
enum PNGChecks {
    static func main() async throws {
        let engine = CutoutEngine()
        let context = CGContext(data: nil, width: 32, height: 16, bitsPerComponent: 8, bytesPerRow: 128,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 32, height: 16))
        let original = SourceImage(pixels: context.makeImage()!, name: "sample.heic")
        context.clear(CGRect(x: 0, y: 0, width: 16, height: 16))
        let cutout = Cutout(source: original, pixels: context.makeImage()!)
        let data = try await engine.png(cutout)
        let image = NSBitmapImageRep(data: data)!
        precondition(image.pixelsWide == 32 && image.pixelsHigh == 16 && image.hasAlpha)
        precondition(image.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        precondition(image.colorAt(x: 31, y: 0)?.alphaComponent == 1)

        let destination = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: destination) }
        try await engine.save(cutout, to: destination)
        let loaded = try await engine.read(destination)
        precondition(loaded.pixels.width == 32 && loaded.pixels.height == 16)
        do {
            _ = try await engine.read(URL(string: "https://example.invalid/image.png")!)
            fatalError("Remote URL accepted")
        } catch ImageIssue.unreadable {}
        print("PNG checks passed")
    }
}
