import Foundation

enum ReviewMode: String, CaseIterable {
    case cutout = "Cutout"
    case compare = "Compare"
    case original = "Original"
    case mask = "Mask"

    var showsMatte: Bool { self == .cutout || self == .compare }
}

enum Matte: String, CaseIterable {
    case grid = "Checkerboard"
    case light = "White"
    case dark = "Black"
}

enum Zoom: String, CaseIterable {
    case fit = "Fit"
    case actual = "100%"
    case detail = "200%"

    // SwiftUI lays out in points. At 100%, one image pixel maps to one display pixel.
    func size(pixels: CGSize, viewport: CGSize, displayScale: CGFloat) -> CGSize {
        let scale: CGFloat
        switch self {
        case .fit:
            scale = min(viewport.width / pixels.width, viewport.height / pixels.height)
        case .actual:
            scale = 1 / displayScale
        case .detail:
            scale = 2 / displayScale
        }
        return CGSize(width: pixels.width * scale, height: pixels.height * scale)
    }
}

struct Review {
    var mode: ReviewMode = .cutout
    var matte: Matte = .grid
    var zoom: Zoom = .fit
    var split: CGFloat = 0.5

    mutating func moveDivider(to fraction: CGFloat) {
        split = min(1, max(0, fraction))
    }

    static func exportName(for filename: String?) -> String {
        guard let filename else { return "Cutout.png" }
        return (filename as NSString).deletingPathExtension + "-cutout.png"
    }
}
