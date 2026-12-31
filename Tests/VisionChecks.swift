import AppKit
import UniformTypeIdentifiers

// Exercise the real Vision request without reading photos or the clipboard.
@main
enum VisionChecks {
    static func fixture() -> Data {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: 768, height: 640, bitsPerComponent: 8,
                            bytesPerRow: 3072, space: space,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(red: 0.85, green: 0.9, blue: 0.96, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: 768, height: 640))
        ctx.setFillColor(red: 0.27, green: 0.16, blue: 0.06, alpha: 1)
        ctx.fill(CGRect(x: 380, y: 460, width: 14, height: 95))
        ctx.setFillColor(red: 0.15, green: 0.54, blue: 0.13, alpha: 1)
        ctx.fillEllipse(in: CGRect(x: 390, y: 513, width: 112, height: 42))
        let colors = [CGColor(red: 1, green: 0.65, blue: 0.43, alpha: 1),
                      CGColor(red: 0.95, green: 0.12, blue: 0.03, alpha: 1),
                      CGColor(red: 0.43, green: 0.02, blue: 0.01, alpha: 1)]
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.35, 1])!
        ctx.addEllipse(in: CGRect(x: 188, y: 120, width: 392, height: 375))
        ctx.clip()
        let light = CGPoint(x: 310, y: 390)
        ctx.drawRadialGradient(gradient, startCenter: light, startRadius: 0, endCenter: light,
                               endRadius: 300, options: .drawsAfterEndLocation)
        return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    }

    @MainActor static func main() async throws {
        _ = NSApplication.shared.setActivationPolicy(.prohibited)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let input = folder.appendingPathComponent("Fruit.png")
        let output = folder.appendingPathComponent("Fruit-cutout.png")
        let original = fixture()
        try original.write(to: input)
        let engine = CutoutEngine()
        let image = try await engine.read(input)
        let result = try await engine.removeBackground(from: image)
        try await engine.save(result, to: output)
        let saved = try Data(contentsOf: output)
        let bitmap = NSBitmapImageRep(data: saved)!
        precondition(bitmap.pixelsWide == 768 && bitmap.pixelsHigh == 640 && bitmap.hasAlpha)
        let center = bitmap.colorAt(x: 384, y: 320)!.usingColorSpace(.sRGB)!
        precondition(center.alphaComponent > 0.95 && center.redComponent > center.blueComponent)
        for x in [12, 755] {
            for y in [12, 627] {
                precondition(bitmap.colorAt(x: x, y: y)!.alphaComponent < 0.05)
            }
        }
        do {
            try await engine.save(result, to: input)
            fatalError("Replaced source image")
        } catch CocoaError.fileWriteFileExists {}
        let untouched = try Data(contentsOf: input)
        precondition(untouched == original)
        print("PASS Vision, 768 × 640 PNG, red center, transparent corners, unchanged input")

        let editor = Editor(result: result)
        func provider() -> NSItemProvider {
            NSItemProvider(item: original as NSData, typeIdentifier: UTType.png.identifier)
        }
        precondition(editor.drop([provider()]))
        precondition(editor.isLoading && !editor.canExport)
        editor.cancel()
        precondition(editor.canExport && editor.result?.source.name == "Fruit.png")

        // Wait for decode so the second cancellation races the Vision stage.
        precondition(editor.drop([provider()]))
        let deadline = ContinuousClock.now + .seconds(15)
        while editor.preview == nil && editor.isLoading && ContinuousClock.now < deadline {
            await Task.yield()
        }
        precondition(editor.preview != nil)
        editor.cancel()
        precondition(!editor.isLoading && editor.preview == nil && editor.canExport)
        precondition(editor.result?.source.name == "Fruit.png")
        precondition(editor.drop([provider()]))
        while editor.isLoading && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        precondition(editor.issue == nil && editor.canExport && editor.result?.source.name == nil)
        editor.clear()
        precondition(editor.result == nil && !editor.canExport)
        print("PASS cancel at import and after decode, retain prior cutout, replace and clear")
    }
}
