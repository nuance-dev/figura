import SwiftUI

struct ReviewCanvas: View {
    let result: Cutout
    @Binding var review: Review
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geometry in
            let viewport = CGSize(width: max(1, geometry.size.width - 40),
                                  height: max(1, geometry.size.height - 40))
            let size = review.zoom.size(pixels: result.size, viewport: viewport, displayScale: displayScale)
            ScrollView([.horizontal, .vertical]) {
                canvas(size)
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .overlay(Rectangle().strokeBorder(.primary.opacity(0.12)))
                    .frame(minWidth: viewport.width, minHeight: viewport.height)
                    .padding(20)
            }
            .defaultScrollAnchor(.center)
        }
        .background(Color(nsColor: .underPageBackgroundColor))
    }

    private func canvas(_ size: CGSize) -> some View {
        let cutout = Image(decorative: result.pixels, scale: 1).resizable()
        let original = Image(decorative: result.source.pixels, scale: 1).resizable()
        return ZStack {
            switch review.mode {
            case .original:
                original
            case .mask:
                // Inspect the final alpha, including transparency in the input.
                Color.black.overlay(Color.white.mask(cutout))
            case .cutout, .compare:
                MatteView(matte: review.matte)
                cutout
                if review.mode == .compare {
                    original
                        .background(MatteView(matte: review.matte))
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: size.width * review.split)
                        }
                    comparison(width: size.width)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(review.mode == .mask ? "Alpha mask. White is visible and black is transparent." : review.mode.rawValue)
    }

    private func comparison(width: CGFloat) -> some View {
        let x = width * review.split
        return ZStack(alignment: .leading) {
            Color.clear
            Rectangle()
                .fill(.white)
                .frame(width: 2)
                .offset(x: x - 1)
            Image(systemName: "arrow.left.and.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 32, height: 32)
                .background(.white, in: Circle())
                .offset(x: min(width - 34, max(2, x - 16)))
        }
        .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            review.moveDivider(to: value.location.x / max(width, 1))
        })
        .focusable()
        .onKeyPress(.leftArrow) {
            adjust(by: -0.05)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            adjust(by: 0.05)
            return .handled
        }
        .help("Drag or use the arrow keys · Original on the left, cutout on the right")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Compare original and cutout")
        .accessibilityValue("\(Int((review.split * 100).rounded())) percent original")
        .accessibilityAdjustableAction { direction in
            adjust(by: direction == .increment ? 0.05 : -0.05)
        }
    }

    private func adjust(by step: CGFloat) {
        review.moveDivider(to: review.split + step)
    }
}

struct MatteView: View {
    let matte: Matte
    var tile: CGFloat = 10
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch matte {
        case .light: Color.white
        case .dark: Color.black
        case .grid:
            // Tile a small texture instead of drawing thousands of cells on every drag.
            let base: CGFloat = scheme == .dark ? 0.24 : 0.98
            let alternate: CGFloat = scheme == .dark ? 0.30 : 0.92
            let pattern = NSImage(size: NSSize(width: tile * 2, height: tile * 2), flipped: false) { rect in
                NSColor(white: base, alpha: 1).setFill()
                NSBezierPath.fill(rect)
                NSColor(white: alternate, alpha: 1).setFill()
                NSBezierPath.fill(NSRect(x: 0, y: 0, width: tile, height: tile))
                NSBezierPath.fill(NSRect(x: tile, y: tile, width: tile, height: tile))
                return true
            }
            Image(nsImage: pattern).resizable(resizingMode: .tile)
        }
    }
}
