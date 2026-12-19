import AppKit
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem?
    private let loginMenuItem = NSMenuItem(title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: "")
    var overlayWindows: [OverlayWindow] = []

    func applicationDidFinishLaunching(_: Notification) {
        setupStatusItem()
        setupOverlayWindows()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        // Hide dock icon since we only want menu bar presence
        NSApp.setActivationPolicy(.accessory)
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "scribble.variable", accessibilityDescription: "Ink")
            button.toolTip = "Ink"
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Ink", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Instructions:", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "  • Hold Option + Shift (⌥⇧) and drag to draw", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "  • Strokes fade after 3 seconds", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(loginMenuItem)
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: ""))

        menu.delegate = self
        statusItem?.menu = menu
    }

    func menuWillOpen(_: NSMenu) {
        // Read it each time, since it can also be changed in System Settings
        loginMenuItem.state = switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .mixed
        default: .off
        }
    }

    @objc private func toggleStartAtLogin() {
        do {
            switch SMAppService.mainApp.status {
            case .enabled: try SMAppService.mainApp.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try SMAppService.mainApp.register()
            }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
    }

    private func setupOverlayWindows() {
        for window in overlayWindows {
            window.contentView = nil
            window.close()
        }

        overlayWindows = NSScreen.screens.map { OverlayWindow(screen: $0) }
        overlayWindows.forEach { $0.orderFront(nil) }
    }

    @objc private func screensChanged() {
        // Also fires for changes that don't move or resize a screen, like the Dock hiding
        guard overlayWindows.map(\.frame) != NSScreen.screens.map(\.frame) else { return }
        setupOverlayWindows()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(self)
    }
}

@main
struct inkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
