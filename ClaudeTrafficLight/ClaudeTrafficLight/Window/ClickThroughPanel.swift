import AppKit

final class ClickThroughPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    // Intercept mouse events before SwiftUI hit-testing so drag always works
    var onMouseDown:    ((NSEvent) -> Void)?
    var onMouseDragged: ((NSEvent) -> Void)?
    var onMouseUp:      ((NSEvent) -> Void)?
    var onRightClick:   ((NSEvent) -> Void)?

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            onMouseDown?(event)
        case .leftMouseDragged:
            onMouseDragged?(event)
        case .leftMouseUp:
            onMouseUp?(event)
        case .rightMouseDown, .rightMouseUp:
            onRightClick?(event)
        default:
            super.sendEvent(event)
        }
    }
}
