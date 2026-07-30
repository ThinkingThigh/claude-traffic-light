import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var previewState: WidgetState = .idle

    var body: some View {
        TabView {
            generalTab.tabItem { Label("General", systemImage: "gearshape") }
            appearanceTab.tabItem { Label("Appearance", systemImage: "paintbrush") }
            advancedTab.tabItem { Label("Advanced", systemImage: "wrench.and.screwdriver") }
        }
        .frame(width: 400, height: 340)
        .padding()
    }

    // MARK: - General

    private var generalTab: some View {
        Form {
            Section("Status File") {
                HStack {
                    TextField("Path", text: $settings.statusFilePath)
                        .textFieldStyle(.roundedBorder)
                    Button("Browse") { browseForFile() }
                }
            }

            Section("Polling") {
                HStack {
                    Text("Interval")
                    Slider(value: $settings.pollInterval, in: 0.3...2.0, step: 0.1)
                    Text(String(format: "%.1fs", settings.pollInterval))
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }

            Section("System") {
                Toggle("Launch at Login", isOn: $settings.autoLaunchEnabled)
                    .onChangeCompat(of: settings.autoLaunchEnabled) {
                        AutoLaunchService.shared.setEnabled(settings.autoLaunchEnabled)
                    }
                Toggle("Enable Logging", isOn: $settings.loggingEnabled)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Appearance

    private var appearanceTab: some View {
        Form {
            Section("Preview") {
                HStack(spacing: 16) {
                    ForEach([WidgetState.idle, .thinking, .pending, .offline], id: \.rawValue) { s in
                        VStack(spacing: 4) {
                            LightBulbView(
                                state: previewState == s ? s : s,
                                shape: settings.lightShape,
                                animationsEnabled: settings.animationsEnabled
                            )
                            .frame(width: 36, height: 36)
                            .onTapGesture { previewState = s }
                            Text(s.label)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Light") {
                Picker("Shape", selection: $settings.lightShape) {
                    Text("Circle").tag("circle")
                    Text("Square").tag("square")
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Size")
                    Slider(value: $settings.widgetSize, in: 30...120, step: 2)
                    Text("\(Int(settings.widgetSize))px")
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }

                HStack {
                    Text("Opacity")
                    Slider(value: $settings.widgetOpacity, in: 0.2...1.0, step: 0.05)
                    Text(String(format: "%.0f%%", settings.widgetOpacity * 100))
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }

                Toggle("Breathing / Blinking Animation", isOn: $settings.animationsEnabled)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Advanced

    private var advancedTab: some View {
        Form {
            Section("Window") {
                Toggle("Always on Top", isOn: $settings.windowAlwaysOnTop)
                Toggle("Click-Through Mode", isOn: $settings.clickThroughEnabled)
                if settings.clickThroughEnabled {
                    Text("Right-click context menu only available from menu bar when click-through is on.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Test States") {
                HStack {
                    ForEach([WidgetState.idle, .thinking, .pending, .offline], id: \.rawValue) { s in
                        Button(s.label) { writeTestState(s) }
                            .buttonStyle(.bordered)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Helpers

    private func browseForFile() {
        let panel = NSOpenPanel()
        panel.title = "Select status.json"
        panel.allowedContentTypes = [.json]
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            settings.statusFilePath = url.path
        }
    }

    private func writeTestState(_ state: WidgetState) {
        let path = (settings.statusFilePath as NSString).expandingTildeInPath
        let dir = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let json = """
        {"state":"\(state.rawValue)","update_time":"\(formatter.string(from: Date()))","message":"test"}
        """
        try? json.data(using: .utf8)?.write(to: URL(fileURLWithPath: path))
    }
}
