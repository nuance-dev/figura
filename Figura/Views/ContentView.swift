import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var editor: Editor

    init(editor: Editor? = nil) {
        _editor = StateObject(wrappedValue: editor ?? Editor())
    }

    @State private var isTargeted = false
    @AppStorage("isDarkMode") private var darkMode: Bool?

    var body: some View {
        ZStack {
            if editor.isLoading {
                LoaderView(preview: editor.preview, cancel: editor.cancel)
            } else if let result = editor.result {
                VStack(spacing: 0) {
                    ReviewCanvas(result: result, review: $editor.review)
                        .contextMenu {
                            Button("Copy Cutout", action: editor.copy)
                            Button("Export PNG…", action: editor.export)
                            Divider()
                            Button("Clear Image", action: editor.clear)
                        }
                    Divider()
                    ExportBar(editor: editor, result: result)
                }
            } else {
                DropZoneView(isTargeted: isTargeted, choose: editor.choose, paste: editor.paste)
            }
        }
        .frame(minWidth: 620, maxWidth: .infinity, minHeight: 420, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay {
            if isTargeted && !editor.isExporting {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.accentColor.opacity(0.08))
                    .strokeBorder(Color.accentColor, lineWidth: 3)
                    .padding(6)
                    .allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL, .image], isTargeted: $isTargeted, perform: editor.drop)
        .toolbar {
            if editor.result != nil && !editor.isLoading {
                ToolbarItem(placement: .navigation) {
                    Menu("New Image", systemImage: "plus") {
                        Button("Open Image…", action: editor.choose)
                        Button("Paste Image", action: editor.paste)
                        Divider()
                        Button("Clear Image", action: editor.clear)
                    }
                    .disabled(editor.isExporting)
                    .help("Replace or clear this image")
                }
                ToolbarItem(placement: .principal) {
                    Picker("Preview", selection: $editor.review.mode) {
                        ForEach(ReviewMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
            } else {
                ToolbarItem(placement: .principal) { Text("Figura").font(.headline) }
            }
            ToolbarItem {
                Menu("Appearance", systemImage: "circle.lefthalf.filled") {
                    Picker("Appearance", selection: $darkMode) {
                        Text("System").tag(nil as Bool?)
                        Text("Light").tag(Optional(false))
                        Text("Dark").tag(Optional(true))
                    }
                    .pickerStyle(.inline)
                }
                .help("Appearance")
            }
        }
        .preferredColorScheme(darkMode.map { $0 ? ColorScheme.dark : .light })
        .focusedSceneObject(editor)
        .onDisappear { editor.cancel() }
        .alert(item: $editor.issue) { issue in
            Alert(title: Text(issue.title), message: Text(issue.rawValue),
                  dismissButton: .default(Text("OK")))
        }
    }
}

private struct ExportBar: View {
    @ObservedObject var editor: Editor
    let result: Cutout

    var body: some View {
        HStack(spacing: 12) {
            if editor.review.mode.showsMatte {
                HStack(spacing: 8) {
                    ForEach(Matte.allCases, id: \.self) { matte in
                        let selected = editor.review.matte == matte
                        Button {
                            editor.review.matte = matte
                        } label: {
                            MatteView(matte: matte, tile: 5)
                                .frame(width: 20, height: 20)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.secondary.opacity(0.5)))
                                .padding(3)
                                .overlay {
                                    if selected { Circle().strokeBorder(Color.accentColor, lineWidth: 2) }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(matte.rawValue) preview background")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .help("\(matte.rawValue) · Preview only")
                    }
                }
                Divider().frame(height: 20)
            }
            Picker("Zoom", selection: $editor.review.zoom) {
                ForEach(Zoom.allCases, id: \.self) { zoom in
                    Text(zoom.rawValue).tag(zoom)
                }
            }
            .labelsHidden()
            .fixedSize()
            .help("Zoom · Scroll to pan")

            VStack(alignment: .leading, spacing: 2) {
                Text(result.source.name ?? "Pasted image")
                    .lineLimit(1).truncationMode(.middle)
                Text(verbatim: "\(result.pixels.width) × \(result.pixels.height) px")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            Spacer(minLength: 0)
            if editor.isExporting {
                ProgressView().controlSize(.small).accessibilityLabel("Preparing PNG")
            }
            Group {
                Button("Copy", systemImage: "doc.on.doc", action: editor.copy)
                    .help("Copy transparent cutout (⌘C)")
                Button("Export PNG…", action: editor.export)
                    .buttonStyle(.borderedProminent)
                    .help("Export transparent cutout (⌘S)")
            }
            .controlSize(.large)
            .disabled(!editor.canExport)
            .fixedSize()
        }
        .padding(.horizontal, 18)
        .frame(height: 64)
        .overlay(alignment: .topTrailing) {
            if let receipt = editor.receipt {
                Label(receipt, systemImage: "checkmark")
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.regularMaterial, in: Capsule())
                    .offset(x: -18, y: -46)
                    .allowsHitTesting(false)
            }
        }
    }
}
