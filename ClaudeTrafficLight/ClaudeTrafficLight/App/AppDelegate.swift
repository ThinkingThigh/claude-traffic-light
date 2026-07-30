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

        windowController.onRightClick = { [weak self] in self?.showContextMenu() }
        windowController.setContentView(hosting)
        windowController.show()
    }

    // MARK: - Menu Bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = menuBarImage(for: .offline)
            button.toolTip = "Claude Traffic Light"
            button.action = #selector(statusItemClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu()
        } else {
            toggleWidget()
        }
    }

    private func updateMenuBarIcon(state: WidgetState) {
        statusItem.button?.image = menuBarImage(for: state)
        statusItem.button?.toolTip = "Claude: \(state.label)"
    }

    private func menuBarImage(for state: WidgetState) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()
        let color = NSColor(cgColor: state.color.cgColor ?? CGColor(gray: 0.5, alpha: 1))
            ?? .gray
        color.setFill()
        let isCircle = state != .offline
        let rect = NSRect(x: 2, y: 2, width: 14, height: 14)
        let path = isCircle
            ? NSBezierPath(ovalIn: rect)
            : NSBezierPath(roundedRect: rect, xRadius: 2, yRadius: 2)
        path.fill()
        image.unlockFocus()
        return image
    }

    // MARK: - Context Menu

    func showContextMenu() {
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

        if let button = statusItem.button {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
        }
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
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func resetPosition() {
        windowController.resetPosition()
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
