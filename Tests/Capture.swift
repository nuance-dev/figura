import SwiftUI

// A local rendering check for a Mac with a window server. Only draws our own
// view hierarchy. No desktop recording, clipboard, update checks or user files.
@main
enum Capture {
    @MainActor
    static func main() throws {
        _ = NSApplication.shared.setActivationPolicy(.prohibited)
        guard CommandLine.arguments.count == 2 else { fatalError("Supply an output directory") }
        let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let asset = "Figura/Resources/Assets.xcassets/Lift.imageset/Lift.svg"
        let lift = NSImage(contentsOfFile: asset)!
        lift.setName("Lift")

        let context = CGContext(data: nil, width: 1200, height: 900, bitsPerComponent: 8,
                                bytesPerRow: 4800, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let bounds = CGRect(x: 0, y: 0, width: 1200, height: 900)
        context.setFillColor(red: 1, green: 0.5, blue: 0.1, alpha: 1)
        context.fillEllipse(in: bounds.insetBy(dx: 260, dy: 110))
        context.clear(CGRect(x: 600, y: 450, width: 600, height: 450))
        let pixels = context.makeImage()!
        context.setBlendMode(.destinationOver)
        context.setFillColor(red: 0.2, green: 0.35, blue: 0.65, alpha: 1)
        context.fill(bounds)
        let source = SourceImage(pixels: context.makeImage()!, name: "Sample.png")
        let result = Cutout(source: source, pixels: pixels)

        let modes: [ReviewMode?] = [nil, .cutout, .compare, .original, .mask]
        for mode in modes {
            let editor = Editor(result: mode == nil ? nil : result)
            editor.review.mode = mode ?? .cutout
            let controller = NSHostingController(rootView: ContentView(editor: editor))
            let window = NSWindow(contentViewController: controller)
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 800, height: 620))
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
            let view = controller.view
            view.layoutSubtreeIfNeeded()
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let png = bitmap.representation(using: .png, properties: [:])!
            let target = directory.appendingPathComponent((mode?.rawValue ?? "Open") + ".png")
            try png.write(to: target, options: .withoutOverwriting)
            window.close()
        }
    }
}
