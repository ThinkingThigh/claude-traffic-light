import AppKit
import SwiftUI
import Combine

final class FloatingWindowController: NSObject {
    private(set) var panel: ClickThroughPanel!
    private var settings: AppSettings
    private var settingsCancellables = Set<AnyCancellable>()
    var onRightClick: (() -> Void)?

    private var dragStartMouse: NSPoint = .zero
    private var dragStartOrigin: NSPoint = .zero

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        buildPanel()
        observeSettings()
    }

    private func buildPanel() {
        let size = settings.widgetSize
        panel = ClickThroughPanel(
            contentRect: NSRect(x: 0, y: 0, width: size, height: size * 3),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.alphaValue = settings.widgetOpacity
        applyLevel()
        panel.ignoresMouseEvents = settings.clickThroughEnabled

        panel.onMouseDown = { [weak self] event in
            guard let self else { return }
            dragStartMouse  = NSEvent.mouseLocation
            dragStartOrigin = panel.frame.origin
        }
        panel.onMouseDragged = { [weak self] event in
            guard let self else { return }
            let cur = NSEvent.mouseLocation
            panel.setFrameOrigin(NSPoint(
                x: dragStartOrigin.x + cur.x - dragStartMouse.x,
                y: dragStartOrigin.y + cur.y - dragStartMouse.y
            ))
        }
        panel.onMouseUp = { [weak self] event in
            guard let self else { return }
            var o = panel.frame.origin
            if let screen = NSScreen.screens.first(where: { $0.frame.intersects(self.panel.frame) }) ?? NSScreen.main {
                let vis = screen.visibleFrame
                let t: CGFloat = 12
                if abs(o.x - vis.minX) < t                         { o.x = vis.minX }
                if abs((o.x + panel.frame.width)  - vis.maxX) < t  { o.x = vis.maxX - panel.frame.width }
                if abs(o.y - vis.minY) < t                         { o.y = vis.minY }
                if abs((o.y + panel.frame.height) - vis.maxY) < t  { o.y = vis.maxY - panel.frame.height }
                panel.setFrameOrigin(o)
            }
            settings.windowOriginX = panel.frame.origin.x
            settings.windowOriginY = panel.frame.origin.y
        }
        panel.onRightClick = { [weak self] _ in
            self?.onRightClick?()
        }

        restorePosition()
    }

    func setContentView(_ view: NSView) {
        panel.contentView = view
    }

    func show() { panel.orderFront(nil) }
    func hide() { panel.orderOut(nil) }
    var isVisible: Bool { panel.isVisible }

    func resetPosition() {
        guard let screen = NSScreen.main else { return }
        let vis = screen.visibleFrame
        let sz = panel.frame.size
        let origin = NSPoint(x: vis.midX - sz.width / 2, y: vis.midY - sz.height / 2)
        panel.setFrameOrigin(origin)
        settings.windowOriginX = origin.x
        settings.windowOriginY = origin.y
    }

    private func restorePosition() {
        let x = settings.windowOriginX
        let y = settings.windowOriginY
        if x < 0 || y < 0 {
            resetPosition()
        } else {
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }

    private func applyLevel() {
        if settings.windowAlwaysOnTop {
            panel.level = .floating
        } else {
            let desktopLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
            panel.level = NSWindow.Level(rawValue: desktopLevel + 1)
        }
    }

    private func applySize() {
        let size = settings.widgetSize
        let origin = panel.frame.origin
        panel.setFrame(NSRect(x: origin.x, y: origin.y, width: size, height: size * 3), display: true)
    }

    private func observeSettings() {
        settings.$windowAlwaysOnTop
            .sink { [weak self] _ in self?.applyLevel() }
            .store(in: &settingsCancellables)
        settings.$clickThroughEnabled
            .sink { [weak self] val in self?.panel.ignoresMouseEvents = val }
            .store(in: &settingsCancellables)
        settings.$widgetOpacity
            .sink { [weak self] val in self?.panel.alphaValue = val }
            .store(in: &settingsCancellables)
        settings.$widgetSize
            .sink { [weak self] _ in self?.applySize() }
            .store(in: &settingsCancellables)
    }
}
