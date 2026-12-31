import SwiftUI

struct DropZoneView: View {
    let isTargeted: Bool
    let choose: () -> Void
    let paste: () -> Void

    var body: some View {
        ZStack {
            Color(nsColor: .textBackgroundColor)
                .contentShape(Rectangle())
                .onTapGesture(perform: choose)
                .accessibilityHidden(true)
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image("Lift")
                        .resizable()
                        .frame(width: 158, height: 124)
                        .padding(.bottom, 8)
                        .accessibilityHidden(true)
                    Text(isTargeted ? "Release to remove the background" : "Drop an image here")
                        .font(.title.weight(.semibold))
                    Text("Remove the background and keep the subject.")
                        .foregroundStyle(.secondary)
                }
                .onTapGesture(perform: choose)
                HStack(spacing: 12) {
                    Button("Choose Image…", action: choose)
                        .buttonStyle(.borderedProminent)
                        .help("Open an image (⌘O)")
                    Button(action: paste) {
                        HStack(spacing: 10) {
                            Text("Paste")
                            Text("⌘V").foregroundStyle(.secondary).accessibilityHidden(true)
                        }
                    }
                }
                .controlSize(.large)
            }
        }
        .overlay(alignment: .bottom) {
            Label("Processed on this Mac with Apple Vision", systemImage: "lock")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)
        }
    }
}
