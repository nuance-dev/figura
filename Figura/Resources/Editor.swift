import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class Editor: ObservableObject {
    @Published private(set) var result: Cutout?
    @Published private(set) var isLoading = false
    @Published private(set) var preview: SourceImage?
    @Published private(set) var isExporting = false
    @Published private(set) var receipt: String?
    @Published var issue: ImageIssue?
    @Published var review = Review()

    private let engine = CutoutEngine()
    private var work: Task<Void, Never>?
    private var feedback: Task<Void, Never>?

    init(result: Cutout? = nil) {
        self.result = result
    }

    var canExport: Bool { result != nil && !isLoading && !isExporting }

    func choose() {
        guard !isExporting else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        load { try await $0.read(url) }
    }

    func paste() {
        guard !isExporting else { return }
        let board = NSPasteboard.general
        if let url = (board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL])?.first {
            load { try await $0.read(url) }
        } else if let data = board.data(forType: .png) ?? board.data(forType: .tiff)
                    ?? NSImage(pasteboard: board)?.tiffRepresentation {
            load { try await $0.decode(data) }
        } else {
            issue = .clipboard
        }
    }

    func drop(_ providers: [NSItemProvider]) -> Bool {
        guard !isExporting, let provider = providers.first(where: {
            $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) ||
            $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
        }) else { return false }
        load { engine in
            if let file = await provider.representation(.fileURL),
               let url = URL(dataRepresentation: file, relativeTo: nil), url.isFileURL,
               let source = try? await engine.read(url) {
                return source
            }
            try Task.checkCancellation()
            guard let data = await provider.representation(.image) else { throw ImageIssue.unreadable }
            return try await engine.decode(data)
        }
        return true
    }

    // Start tracking the task before requesting provider data. A slow drop can finish
    // even after another drop, Clear, or Cancel. Never publish from a cancelled task.
    private func load(_ read: @escaping (CutoutEngine) async throws -> SourceImage) {
        cancel()
        issue = nil
        receipt = nil
        isLoading = true
        work = Task {
            defer {
                if !Task.isCancelled {
                    isLoading = false
                    preview = nil
                }
            }
            do {
                let source = try await read(engine)
                try Task.checkCancellation()
                preview = source
                let next = try await engine.removeBackground(from: source)
                try Task.checkCancellation()
                result = next
                review = Review()
            } catch {
                guard !Task.isCancelled else { return }
                issue = error as? ImageIssue ?? .processing
            }
        }
    }

    func cancel() {
        work?.cancel()
        work = nil
        isLoading = false
        preview = nil
    }

    func clear() {
        guard !isExporting else { return }
        cancel()
        result = nil
        receipt = nil
        review = Review()
    }

    func export() {
        guard canExport, let result else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = Review.exportName(for: result.source.name)
        panel.title = "Export Transparent PNG"
        panel.prompt = "Export"
        panel.message = "Choose a new filename. Existing files are kept."
        panel.isExtensionHidden = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        send(result, to: url)
    }

    func copy() {
        guard canExport, let result else { return }
        send(result, to: nil)
    }

    private func send(_ cutout: Cutout, to url: URL?) {
        isExporting = true
        receipt = nil
        Task {
            defer { isExporting = false }
            do {
                if let url {
                    try await engine.save(cutout, to: url)
                    receipt = "PNG exported"
                } else {
                    let data = try await engine.png(cutout)
                    let board = NSPasteboard.general
                    board.clearContents()
                    guard board.setData(data, forType: .png) else { throw ImageIssue.copy }
                    receipt = "Cutout copied"
                }
                if let receipt {
                    AccessibilityNotification.Announcement(receipt).post()
                }
                feedback?.cancel()
                feedback = Task {
                    try? await Task.sleep(for: .seconds(2))
                    if !Task.isCancelled { receipt = nil }
                }
            } catch {
                issue = url == nil ? .copy : .save
            }
        }
    }
}

private extension NSItemProvider {
    func representation(_ type: UTType) async -> Data? {
        guard hasItemConformingToTypeIdentifier(type.identifier) else { return nil }
        return await withCheckedContinuation { continuation in
            loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }
}
