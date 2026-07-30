import AppKit

final class WindowPositionManager {
    private weak var panel: NSPanel?
    private var dragStartMouseLocation: NSPoint = .zero
    private var dragStartWindowOrigin: NSPoint = .zero
    private let snapThreshold: CGFloat = 12

    init(panel: NSPanel) {
        self.panel = panel
    }

    func beginDrag(event: NSEvent) {
        dragStartMouseLocation = NSEvent.mouseLocation
        dragStartWindowOrigin = panel?.frame.origin ?? .zero
    }

    func updateDrag(event: NSEvent) {
        guard let panel else { return }
        let current = NSEvent.mouseLocation
        let dx = current.x - dragStartMouseLocation.x
        let dy = current.y - dragStartMouseLocation.y
        let newOrigin = NSPoint(
            x: dragStartWindowOrigin.x + dx,
            y: dragStartWindowOrigin.y + dy
        )
        panel.setFrameOrigin(newOrigin)
    }

    func endDrag(settings: AppSettings) {
        guard let panel else { return }
        let snapped = snapToEdge(frame: panel.frame)
        panel.setFrameOrigin(snapped.origin)
        settings.windowOriginX = snapped.origin.x
        settings.windowOriginY = snapped.origin.y
    }

    private func snapToEdge(frame: NSRect) -> NSRect {
        guard let screen = NSScreen.screens.first(where: { $0.frame.intersects(frame) })
                            ?? NSScreen.main else { return frame }
        let vis = screen.visibleFrame
        var origin = frame.origin

        // Left
        if abs(origin.x - vis.minX) < snapThreshold {
            origin.x = vis.minX
        }
        // Right
        if abs((origin.x + frame.width) - vis.maxX) < snapThreshold {
            origin.x = vis.maxX - frame.width
        }
        // Bottom
        if abs(origin.y - vis.minY) < snapThreshold {
            origin.y = vis.minY
        }
        // Top
        if abs((origin.y + frame.height) - vis.maxY) < snapThreshold {
            origin.y = vis.maxY - frame.height
        }

        return NSRect(origin: origin, size: frame.size)
    }
}
