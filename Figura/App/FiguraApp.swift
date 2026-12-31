import SwiftUI
import AppKit

@main
struct FiguraApp: App {
    @StateObject private var menuBarController = MenuBarController()
    @State private var showingUpdateSheet = false
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(menuBarController)
                .sheet(isPresented: $showingUpdateSheet) {
                    MenuBarView(updater: menuBarController.updater)
                        .environmentObject(menuBarController)
                }
                .onAppear {
                    // Check for updates when app launches
                    menuBarController.updater.checkForUpdates()
                    
                    // Set up observer for update availability
                    menuBarController.updater.onUpdateAvailable = {
                        showingUpdateSheet = true
                    }
                }
        }
        .defaultSize(width: 800, height: 620)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            ImageCommands()
            CommandGroup(after: .appInfo) {
                Button("Check for Updates...") {
                    showingUpdateSheet = true
                    menuBarController.updater.checkForUpdates()
                }
                .keyboardShortcut("U", modifiers: [.command])
                
                if menuBarController.updater.updateAvailable {
                    Button("Download Update") {
                        if let url = menuBarController.updater.downloadURL {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
                
                Divider()
            }
        }
    }
}

private struct ImageCommands: Commands {
    @FocusedObject private var editor: Editor?

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Open Image…") { editor?.choose() }
                .keyboardShortcut("o")
                .disabled(editor?.isExporting != false)
        }
        CommandGroup(replacing: .saveItem) {
            Button("Export PNG…") { editor?.export() }
                .keyboardShortcut("s")
                .disabled(editor?.canExport != true)
        }
        CommandGroup(replacing: .pasteboard) {
            Button("Copy Cutout") { editor?.copy() }
                .keyboardShortcut("c")
                .disabled(editor?.canExport != true)
            Button("Paste Image") { editor?.paste() }
                .keyboardShortcut("v")
                .disabled(editor?.isExporting != false)
            Divider()
            Button("Clear Image") { editor?.clear() }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(editor?.canExport != true)
        }
        CommandGroup(after: .toolbar) {
            ForEach(Array(ReviewMode.allCases.enumerated()), id: \.offset) { index, mode in
                Button(mode.rawValue) { editor?.review.mode = mode }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))))
                    .disabled(editor?.result == nil || editor?.isLoading == true)
            }
        }
    }
}
