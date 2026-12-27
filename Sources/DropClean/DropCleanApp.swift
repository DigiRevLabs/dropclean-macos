import AppKit
import DropCleanCore
import SwiftUI

@main
struct DropCleanApp: App {
    @Environment(\.openWindow) private var openWindow
    @AppStorage("dropclean.hasSeenWelcome") private var hasSeenWelcome = false
    @StateObject private var manager = DropCleanManager()
    @State private var isFloating = true

    var body: some Scene {
        Window("DropClean", id: "main") {
            Group {
                if hasSeenWelcome {
                    DropCleanView(
                        manager: manager,
                        isWindowMode: true,
                        isFloating: $isFloating
                    )
                } else {
                    WelcomeView {
                        withAnimation(.easeOut(duration: 0.25)) {
                            hasSeenWelcome = true
                        }
                    }
                }
            }
            .background(WindowConfigurator(isFloating: isFloating))
            .onAppear {
                NSApp.activate(ignoringOtherApps: true)
            }
            .onOpenURL { url in
                if url.isFileURL {
                    manager.process(urls: [url])
                }
            }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        MenuBarExtra {
            DropCleanView(
                manager: manager,
                isWindowMode: false,
                onOpenMainWindow: {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
            )
        } label: {
            Image(systemName: manager.isProcessing ? "sparkles" : "shield.lefthalf.filled")
        }
        .menuBarExtraStyle(.window)
    }
}
