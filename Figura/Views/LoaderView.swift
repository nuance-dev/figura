import SwiftUI

struct LoaderView: View {
    let preview: SourceImage?
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            if let preview {
                Image(decorative: preview.pixels, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 280, maxHeight: 240)
            }
            HStack {
                ProgressView().controlSize(.small)
                Text(preview == nil ? "Opening image…" : "Finding the subject on this Mac…")
            }
            .accessibilityElement(children: .combine)
            Button("Cancel", action: cancel)
                .keyboardShortcut(.cancelAction)
        }
        .padding()
    }
}
