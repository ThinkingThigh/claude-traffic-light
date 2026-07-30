import Foundation
import Combine

final class AppSettings: ObservableObject {
    // File polling
    @Published var statusFilePath: String {
        didSet { UserDefaults.standard.set(statusFilePath, forKey: "statusFilePath") }
    }
    @Published var pollInterval: Double {
        didSet { UserDefaults.standard.set(pollInterval, forKey: "pollInterval") }
    }

    // Appearance
    @Published var widgetSize: Double {
        didSet { UserDefaults.standard.set(widgetSize, forKey: "widgetSize") }
    }
    @Published var widgetOpacity: Double {
        didSet { UserDefaults.standard.set(widgetOpacity, forKey: "widgetOpacity") }
    }
    @Published var lightShape: String {
        didSet { UserDefaults.standard.set(lightShape, forKey: "lightShape") }
    }
    @Published var animationsEnabled: Bool {
        didSet { UserDefaults.standard.set(animationsEnabled, forKey: "animationsEnabled") }
    }

    // Window behavior
    @Published var windowAlwaysOnTop: Bool {
        didSet { UserDefaults.standard.set(windowAlwaysOnTop, forKey: "windowAlwaysOnTop") }
    }
    @Published var clickThroughEnabled: Bool {
        didSet { UserDefaults.standard.set(clickThroughEnabled, forKey: "clickThroughEnabled") }
    }
    @Published var windowOriginX: Double {
        didSet { UserDefaults.standard.set(windowOriginX, forKey: "windowOriginX") }
    }
    @Published var windowOriginY: Double {
        didSet { UserDefaults.standard.set(windowOriginY, forKey: "windowOriginY") }
    }

    // System
    @Published var autoLaunchEnabled: Bool {
        didSet { UserDefaults.standard.set(autoLaunchEnabled, forKey: "autoLaunchEnabled") }
    }
    @Published var loggingEnabled: Bool {
        didSet { UserDefaults.standard.set(loggingEnabled, forKey: "loggingEnabled") }
    }

    init() {
        let d = UserDefaults.standard
        let home = FileManager.default.homeDirectoryForCurrentUser.path

        statusFilePath  = d.string(forKey: "statusFilePath") ?? "\(home)/.claude_widget/status.json"
        pollInterval    = d.object(forKey: "pollInterval")    != nil ? d.double(forKey: "pollInterval")    : 0.5
        widgetSize      = d.object(forKey: "widgetSize")      != nil ? d.double(forKey: "widgetSize")      : 60.0
        widgetOpacity   = d.object(forKey: "widgetOpacity")   != nil ? d.double(forKey: "widgetOpacity")   : 1.0
        lightShape      = d.string(forKey: "lightShape")      ?? "circle"
        animationsEnabled   = d.object(forKey: "animationsEnabled")   != nil ? d.bool(forKey: "animationsEnabled")   : true
        windowAlwaysOnTop   = d.object(forKey: "windowAlwaysOnTop")   != nil ? d.bool(forKey: "windowAlwaysOnTop")   : true
        clickThroughEnabled = d.object(forKey: "clickThroughEnabled") != nil ? d.bool(forKey: "clickThroughEnabled") : false
        windowOriginX   = d.object(forKey: "windowOriginX")  != nil ? d.double(forKey: "windowOriginX")  : -1
        windowOriginY   = d.object(forKey: "windowOriginY")  != nil ? d.double(forKey: "windowOriginY")  : -1
        autoLaunchEnabled   = d.object(forKey: "autoLaunchEnabled")   != nil ? d.bool(forKey: "autoLaunchEnabled")   : false
        loggingEnabled      = d.object(forKey: "loggingEnabled")      != nil ? d.bool(forKey: "loggingEnabled")      : false
    }
}
