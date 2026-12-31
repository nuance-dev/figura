#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

@main
enum ReviewChecks {
    static func main() {
        var review = Review()
        precondition(review.mode == .cutout && review.zoom == .fit && review.matte == .grid)
        precondition(ReviewMode.allCases.filter(\.showsMatte) == [.cutout, .compare])
        precondition(Review.exportName(for: "fern.large.heic") == "fern.large-cutout.png")
        precondition(Review.exportName(for: "無題") == "無題-cutout.png")
        precondition(Review.exportName(for: nil) == "Cutout.png")

        review.moveDivider(to: -0.25)
        precondition(review.split == 0)
        review.moveDivider(to: 1.5)
        precondition(review.split == 1)
        review.moveDivider(to: 0.35)
        precondition(review.split == 0.35)

        let viewport = CGSize(width: 600, height: 400)
        let wide = CGSize(width: 3000, height: 1500)
        let tall = CGSize(width: 1500, height: 3000)
        precondition(Zoom.fit.size(pixels: wide, viewport: viewport, displayScale: 2)
                     == CGSize(width: 600, height: 300))
        precondition(Zoom.fit.size(pixels: tall, viewport: viewport, displayScale: 1)
                     == CGSize(width: 200, height: 400))
        precondition(Zoom.actual.size(pixels: wide, viewport: viewport, displayScale: 2)
                     == CGSize(width: 1500, height: 750))
        precondition(Zoom.actual.size(pixels: wide, viewport: viewport, displayScale: 1) == wide)
        precondition(Zoom.detail.size(pixels: wide, viewport: viewport, displayScale: 2) == wide)
        print("Review checks passed")
    }
}
