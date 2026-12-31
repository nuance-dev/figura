import AppKit
import CoreImage.CIFilterBuiltins
import ImageIO
import UniformTypeIdentifiers
import Vision

struct SourceImage {
    let pixels: CGImage
    let name: String?
}

struct Cutout {
    let source: SourceImage
    let pixels: CGImage

    var size: CGSize { CGSize(width: pixels.width, height: pixels.height) }
}

enum ImageIssue: String, Error, Identifiable {
    case unreadable = "Choose a readable image file, such as a JPEG, HEIC or PNG."
    case clipboard = "Copy an image or a file from Finder, then paste again."
    case noSubject = "Try a photo with a clearer separation between the subject and its background."
    case processing = "Apple Vision couldn’t finish this image. Try again or choose another photo."
    case copy = "Couldn’t copy the cutout. Try exporting a PNG instead."
    case save = "Choose a new filename in a writable folder with enough space."

    var id: String { rawValue }
    var title: String {
        switch self {
        case .unreadable: return "Can’t open image"
        case .clipboard: return "No image on the clipboard"
        case .noSubject: return "No subject found"
        case .processing: return "Background removal failed"
        case .copy, .save: return "Export failed"
        }
    }
}

// Serialize expensive work per window. Only immutable pixels cross back to the UI.
actor CutoutEngine {
    private let context = CIContext()

    func read(_ url: URL) throws -> SourceImage {
        try Task.checkCancellation()
        guard url.isFileURL, ["", "localhost"].contains(url.host?.lowercased() ?? "") else {
            throw ImageIssue.unreadable
        }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw ImageIssue.unreadable }
        return try decode(data, name: url.lastPathComponent)
    }

    func decode(_ data: Data, name: String? = nil) throws -> SourceImage {
        try Task.checkCancellation()
        if let image = CIImage(data: data, options: [.applyOrientationProperty: true]),
           let pixels = context.createCGImage(image, from: image.extent) {
            return SourceImage(pixels: pixels, name: name)
        }
        // Keep support for formats that AppKit can rasterize but Core Image can't open.
        guard let pixels = NSImage(data: data)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { throw ImageIssue.unreadable }
        return SourceImage(pixels: pixels, name: name)
    }

    func removeBackground(from source: SourceImage) throws -> Cutout {
        try Task.checkCancellation()
        let image = CIImage(cgImage: source.pixels)
        let handler = VNImageRequestHandler(ciImage: image)
        let request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        try Task.checkCancellation()
        guard let observation = request.results?.first, !observation.allInstances.isEmpty
        else { throw ImageIssue.noSubject }

        let mask = try observation.generateScaledMaskForImage(forInstances: observation.allInstances, from: handler)
        try Task.checkCancellation()
        guard CVPixelBufferGetWidth(mask) == source.pixels.width,
              CVPixelBufferGetHeight(mask) == source.pixels.height else { throw ImageIssue.processing }
        let filter = CIFilter.blendWithMask()
        filter.inputImage = image
        filter.backgroundImage = CIImage(color: .clear).cropped(to: image.extent)
        // Mask samples are coverage values, independent of the working color space.
        filter.maskImage = CIImage(cvPixelBuffer: mask, options: [.colorSpace: NSNull()])
        guard let output = filter.outputImage,
              let pixels = context.createCGImage(output, from: image.extent)
        else { throw ImageIssue.processing }
        try Task.checkCancellation()
        return Cutout(source: source, pixels: pixels)
    }

    // Both destinations consume the same full-resolution PNG. No view state or source metadata.
    func png(_ cutout: Cutout) throws -> Data {
        let data = NSMutableData()
        guard let writer = CGImageDestinationCreateWithData(data as CFMutableData, UTType.png.identifier as CFString, 1, nil)
        else { throw ImageIssue.save }
        CGImageDestinationAddImage(writer, cutout.pixels, nil)
        guard CGImageDestinationFinalize(writer) else { throw ImageIssue.save }
        return data as Data
    }

    func save(_ cutout: Cutout, to url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        // Protect the input even if a file appeared after the save panel closed.
        let data = try png(cutout)
        try Task.checkCancellation()
        try data.write(to: url, options: .withoutOverwriting)
    }
}
