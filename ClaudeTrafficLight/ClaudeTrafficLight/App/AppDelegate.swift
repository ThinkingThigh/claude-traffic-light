import AppKit
import SwiftUI
import Combine

// Observable bridge so SwiftUI TrafficLightView can react to poller state changes
final class WidgetStateHolder: ObservableObject {
    @Published var state: WidgetState = .offline
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = AppSettings()
    private var poller: StatusFilePoller!
    private var windowController: FloatingWindowController!
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var pollerCancellable: AnyCancellable?
    let stateHolder = WidgetStateHolder()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        poller = StatusFilePoller(settings: settings)
        windowController = FloatingWindowController(settings: settings)

        buildAndShowWidget()
        setupMenuBar()

        pollerCancellable = poller.$currentState
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.stateHolder.state = state
                self?.updateMenuBarIcon(state: state)
            }

        poller.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: - Widget

    private func buildAndShowWidget() {
        let view = WidgetRootView()
            .environmentObject(settings)
            .environmentObject(stateHolder)

        let hosting = NSHostingView(rootView: view)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = .clear

        windowController.setContentView(hosting)
        windowController.show()
    }

    // MARK: - Menu Bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        print("[CTL] statusItem created, button=\(String(describing: statusItem.button))")
        if let button = statusItem.button {
            let img = menuBarImage(for: .offline)
            print("[CTL] image size=\(img.size) isValid=\(img.isValid)")
            button.image = img
            button.toolTip = "Claude Traffic Light"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        print("[CTL] menu assigned")
    }

    private func updateMenuBarIcon(state: WidgetState) {
        statusItem.button?.image = menuBarImage(for: state)
        statusItem.button?.toolTip = "Claude: \(state.label)"
    }

    private func menuBarImage(for state: WidgetState) -> NSImage {
        let cfg = NSImage.SymbolConfiguration(pointSize: 12, weight: .medium)
        let name: String
        switch state {
        case .idle:     name = "circle.fill"
        case .thinking: name = "circle.dotted"
        case .pending:  name = "exclamationmark.circle.fill"
        case .offline:  name = "circle"
        }
        if let sf = NSImage(systemSymbolName: name, accessibilityDescription: state.label)?
            .withSymbolConfiguration(cfg) {
            sf.isTemplate = true
            return sf
        }
        // fallback: plain filled circle
        let img = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { _ in
            NSColor.labelColor.setFill()
            NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 12, height: 12)).fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    // MARK: - Context Menu

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let toggleItem = NSMenuItem(
            title: windowController.isVisible ? "Hide Widget" : "Show Widget",
            action: #selector(toggleWidget),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(.separator())

        let topItem = NSMenuItem(title: "Always on Top", action: #selector(toggleAlwaysOnTop), keyEquivalent: "")
        topItem.target = self
        topItem.state = settings.windowAlwaysOnTop ? .on : .off
        menu.addItem(topItem)

        let ctItem = NSMenuItem(title: "Click-Through", action: #selector(toggleClickThrough), keyEquivalent: "")
        ctItem.target = self
        ctItem.state = settings.clickThroughEnabled ? .on : .off
        menu.addItem(ctItem)

        menu.addItem(.separator())

        let stateItem = NSMenuItem(title: "State: \(stateHolder.state.label)", action: nil, keyEquivalent: "")
        stateItem.isEnabled = false
        menu.addItem(stateItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let resetItem = NSMenuItem(title: "Reset Position", action: #selector(resetPosition), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit Claude Traffic Light", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        return menu
    }

    // MARK: - Actions

    @objc private func toggleWidget() {
        if windowController.isVisible {
            windowController.hide()
        } else {
            windowController.show()
        }
    }

    @objc private func toggleAlwaysOnTop() {
        settings.windowAlwaysOnTop.toggle()
    }

    @objc private func toggleClickThrough() {
        settings.clickThroughEnabled.toggle()
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView().environmentObject(settings)
            let hosting = NSHostingController(rootView: view)
            let win = NSWindow(contentViewController: hosting)
            win.title = "Settings"
            win.styleMask = [.titled, .closable]
            win.isReleasedWhenClosed = false
            settingsWindow = win
        }
        settingsWindow?.center()
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func resetPosition() {
        windowController.resetPosition()
    }
}

extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        for item in buildMenu().items {
            menu.addItem(item)
        }
    }
}

// Root SwiftUI view that bridges the ObservableObject state to TrafficLightView
private struct WidgetRootView: View {
    @EnvironmentObject var stateHolder: WidgetStateHolder
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        TrafficLightView(state: stateHolder.state)
    }
}
