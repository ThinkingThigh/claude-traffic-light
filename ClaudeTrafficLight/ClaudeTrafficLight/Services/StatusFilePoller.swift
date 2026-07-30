import Foundation
import Combine

final class StatusFilePoller: ObservableObject {
    @Published private(set) var currentState: WidgetState = .offline

    private var fileSource: DispatchSourceFileSystemObject?
    private var heartbeatTimer: Timer?
    private var lastMtime: timespec = timespec()
    private var lastUpdateTime: Date?
    private var lastReadState: WidgetState = .offline
    private var settings: AppSettings
    private var settingsCancellables = Set<AnyCancellable>()
    // Only thinking/pending go stale — idle means Claude finished and is genuinely idle.
    private let staleTimeout: TimeInterval = 30.0

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    init(settings: AppSettings) {
        self.settings = settings

        settings.$statusFilePath
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.restart() }
            .store(in: &settingsCancellables)

        settings.$pollInterval
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.restartHeartbeat() }
            .store(in: &settingsCancellables)
    }

    func start() {
        restart()
    }

    func stop() {
        fileSource?.cancel()
        fileSource = nil
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }

    private func restart() {
        stop()
        let path = (settings.statusFilePath as NSString).expandingTildeInPath
        setupFileSource(path: path)
        startHeartbeat()
        readAndPublish(path: path)
    }

    private func setupFileSource(path: String) {
        let fd = open(path, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename],
            queue: DispatchQueue.global(qos: .utility)
        )
        source.setEventHandler { [weak self] in
            guard let self else { return }
            let data = source.data
            if data.contains(.delete) || data.contains(.rename) {
                DispatchQueue.main.async { self.restart() }
            } else {
                self.readAndPublish(path: path)
            }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        fileSource = source
    }

    private func startHeartbeat() {
        heartbeatTimer?.invalidate()
        let interval = max(0.3, min(2.0, settings.pollInterval))
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.checkStale()
        }
    }

    private func restartHeartbeat() {
        startHeartbeat()
    }

    private func checkStale() {
        guard let last = lastUpdateTime else {
            let path = (settings.statusFilePath as NSString).expandingTildeInPath
            readAndPublish(path: path)
            return
        }
        // Only mark offline if the last known state was active (thinking/pending)
        // and the file hasn't been updated for a while — indicating Claude crashed/exited.
        // idle and offline states don't go stale.
        let isActive = lastReadState == .thinking || lastReadState == .pending
        if isActive && Date().timeIntervalSince(last) > staleTimeout {
            DispatchQueue.main.async { [weak self] in
                self?.currentState = .offline
            }
        }
    }

    private func readAndPublish(path: String) {
        var st = stat()
        guard stat(path, &st) == 0 else {
            DispatchQueue.main.async { [weak self] in
                self?.currentState = .offline
            }
            return
        }

        let mtime = st.st_mtimespec
        guard mtime.tv_sec != lastMtime.tv_sec || mtime.tv_nsec != lastMtime.tv_nsec else { return }
        lastMtime = mtime

        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let payload = try? JSONDecoder().decode(StatusPayload.self, from: data) else {
            DispatchQueue.main.async { [weak self] in
                self?.currentState = .offline
            }
            return
        }

        let parsedDate = dateFormatter.date(from: payload.update_time)
            ?? ISO8601DateFormatter().date(from: payload.update_time)
        lastUpdateTime = parsedDate

        let state: WidgetState
        switch payload.state {
        case "idle":     state = .idle
        case "thinking": state = .thinking
        case "pending":  state = .pending
        default:         state = .offline
        }

        lastReadState = state
        DispatchQueue.main.async { [weak self] in
            self?.currentState = state
        }

        if settings.loggingEnabled {
            appendLog(state: state, message: payload.message)
        }
    }

    private func appendLog(state: WidgetState, message: String) {
        let dir = URL(fileURLWithPath: (settings.statusFilePath as NSString).deletingLastPathComponent)
        let logURL = dir.appendingPathComponent("widget.log")
        let line = "[\(ISO8601DateFormatter().string(from: Date()))] \(state.rawValue) \(message)\n"
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logURL.path) {
                if let fh = try? FileHandle(forWritingTo: logURL) {
                    fh.seekToEndOfFile()
                    fh.write(data)
                    try? fh.close()
                }
            } else {
                try? data.write(to: logURL)
            }
        }
    }
}
