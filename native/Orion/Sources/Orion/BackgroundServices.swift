import AppKit
import Foundation

/*
 Background services: every LaunchAgent ORION depends on, plus the phone-link
 login item, as one list that Settings can switch on and off and that a full
 shutdown can stop together.

 Toggle state lives ONLY in ~/.openclaw/orion-controlled/services.json so the
 watchdog (a separate script) reads the same truth. Missing file = everything on.
*/

// MARK: Definitions

struct BackgroundService: Equatable, Identifiable {
    enum Kind { case agent, dashboard, phoneLink, app }
    let label: String
    let name: String
    let detail: String
    let kind: Kind
    var warning: String? = nil
    var id: String { label }

    static let all: [BackgroundService] = [
        .init(label: "ai.openclaw.gateway", name: "Gateway", detail: "The brain. Every answer ORION gives comes through it.", kind: .agent,
              warning: "Off means ORION can't answer."),
        .init(label: "com.nickmadaio.orion.tts", name: "Voice (speech)", detail: "Speaks ORION's replies out loud.", kind: .agent),
        .init(label: "com.nickmadaio.orion.voiceid", name: "Voice ID", detail: "Recognises your voice so others don't trigger him.", kind: .agent),
        .init(label: "com.nickmadaio.orion.remote", name: "Remote bridge", detail: "Lets the phone reach this Mac.", kind: .agent),
        .init(label: "com.nickmadaio.orion.watchdog", name: "Watchdog", detail: "Every minute, relaunches the app, phone link and Ollama if they are down.", kind: .agent),
        .init(label: "com.nickmadaio.orion.ollama-env", name: "Ollama model limit", detail: "Keeps at most 2 local models loaded at once.", kind: .agent),
        .init(label: "com.nickmadaio.orion.dashboard", name: "Open ORION at login", detail: "Opens the app when you log in.", kind: .dashboard),
        .init(label: OllamaApp.label, name: "Ollama (local models)", detail: "Runs ORION's local models. Atlas uses it too.", kind: .app),
        .init(label: PhoneLink.helperID, name: "Phone link", detail: "Syncs ORION with your iPhone over CloudKit.", kind: .phoneLink),
    ]
    static let watchdogLabel = "com.nickmadaio.orion.watchdog"
}

// MARK: Shared state file

struct ServicesFile: Codable, Equatable {
    var version = 1
    var disabled: [String] = []
    var shutdown = false
    var updatedAt = ""

    init(version: Int = 1, disabled: [String] = [], shutdown: Bool = false, updatedAt: String = "") {
        self.version = version; self.disabled = disabled; self.shutdown = shutdown; self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        disabled = try c.decodeIfPresent([String].self, forKey: .disabled) ?? []
        shutdown = try c.decodeIfPresent(Bool.self, forKey: .shutdown) ?? false
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt) ?? ""
    }

    func isEnabled(_ label: String) -> Bool { !disabled.contains(label) }

    func setting(_ label: String, enabled: Bool) -> ServicesFile {
        let rest = disabled.filter { $0 != label }
        return ServicesFile(version: version, disabled: enabled ? rest : rest + [label], shutdown: shutdown, updatedAt: updatedAt)
    }

    func with(shutdown flag: Bool) -> ServicesFile {
        ServicesFile(version: version, disabled: disabled, shutdown: flag, updatedAt: updatedAt)
    }
}

struct ServicesStore {
    let url: URL

    static var live: ServicesStore {
        ServicesStore(url: FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".openclaw/orion-controlled/services.json"))
    }

    func read() -> ServicesFile {
        guard let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(ServicesFile.self, from: data) else { return ServicesFile() }
        return file
    }

    func isEnabled(_ label: String) -> Bool { read().isEnabled(label) }

    @discardableResult
    func write(_ file: ServicesFile, now: Date = Date()) -> Bool {
        let stamped = ServicesFile(version: file.version, disabled: file.disabled, shutdown: file.shutdown,
                                   updatedAt: ISO8601DateFormatter().string(from: now))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let dir = url.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let temp = dir.appendingPathComponent(".services.json.\(UUID().uuidString).tmp")
            try encoder.encode(stamped).write(to: temp)
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
            return true
        } catch {
            NSLog("ORION services.json write failed: \(error.localizedDescription)")
            return false
        }
    }
}

// MARK: Runners

protocol LaunchctlRunning {
    /// Returns the exit status (-1 when launchctl could not be started).
    func run(_ arguments: [String]) -> Int32
}

struct SystemLaunchctl: LaunchctlRunning {
    func run(_ arguments: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            return -1
        }
    }
}

protocol PhoneLinkControlling {
    func enable()
    func disable()
    func terminateHelper()
}

struct LivePhoneLink: PhoneLinkControlling {
    func enable() { PhoneLink.ensureRunning() }
    func disable() {
        terminateHelper()
        try? PhoneLink.service.unregister()
    }
    func terminateHelper() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: PhoneLink.helperID) { app.terminate() }
    }
}

/// Ollama.app, which is not one of our LaunchAgents.
protocol AppControlling {
    var installed: Bool { get }
    func isRunning() -> Bool
    func start()
    func quit()
}

enum OllamaApp {
    static let label = "com.ollama.ollama"
    static let bundleID = "com.electron.ollama"
}

struct LiveOllama: AppControlling {
    var installed: Bool { FileManager.default.fileExists(atPath: "/Applications/Ollama.app") }
    private func apps() -> [NSRunningApplication] { NSRunningApplication.runningApplications(withBundleIdentifier: OllamaApp.bundleID) }
    func isRunning() -> Bool {
        if !apps().isEmpty { return true }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        p.arguments = ["-x", "ollama"]
        p.standardOutput = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }
    func start() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-g", "-a", "Ollama"]
        try? p.run()
    }
    /// Ollama cancels a polite quit ("User canceled", seen live 2026-11-29), so
    /// ask first, then force it; force-quitting the app takes `ollama serve`
    /// and its model runners down with it. Leftovers get a SIGTERM.
    func quit() {
        apps().forEach { _ = $0.terminate() }
        for _ in 0..<6 where !apps().isEmpty { Thread.sleep(forTimeInterval: 0.5) }
        apps().forEach { _ = $0.forceTerminate() }
        Thread.sleep(forTimeInterval: 1)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        p.arguments = ["-TERM", "-f", "/Applications/Ollama.app/Contents/Resources/"]
        try? p.run()
        p.waitUntilExit()
    }
}

// MARK: Controller

enum ServiceStatus: Equatable {
    case running, stopped, notInstalled
}

struct ServiceController {
    var runner: LaunchctlRunning = SystemLaunchctl()
    var store: ServicesStore = .live
    var phoneLink: PhoneLinkControlling = LivePhoneLink()
    var ollama: AppControlling = LiveOllama()
    var launchAgentsDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents")
    var uid: UInt32 = getuid()
    var services: [BackgroundService] = BackgroundService.all

    private var domain: String { "gui/\(uid)" }
    private func target(_ label: String) -> String { "\(domain)/\(label)" }
    private func plist(_ label: String) -> String { launchAgentsDir.appendingPathComponent("\(label).plist").path }

    func installed(_ service: BackgroundService) -> Bool {
        switch service.kind {
        case .phoneLink: return PhoneLink.embedded
        case .app: return ollama.installed
        default: return FileManager.default.fileExists(atPath: plist(service.label))
        }
    }

    func isLoaded(_ label: String) -> Bool { runner.run(["print", target(label)]) == 0 }

    func status(_ service: BackgroundService) -> ServiceStatus {
        guard installed(service) else { return .notInstalled }
        switch service.kind {
        case .phoneLink:
            return NSRunningApplication.runningApplications(withBundleIdentifier: service.label).isEmpty ? .stopped : .running
        case .app:
            return ollama.isRunning() ? .running : .stopped
        case .dashboard:
            return store.isEnabled(service.label) ? .running : .stopped
        case .agent:
            return isLoaded(service.label) ? .running : .stopped
        }
    }

    // On: enable, then bootstrap if it is not loaded. Off: bootout, then disable.
    func apply(_ service: BackgroundService, enabled: Bool) {
        if service.kind == .phoneLink {
            enabled ? phoneLink.enable() : phoneLink.disable()
            return
        }
        if service.kind == .app {
            guard installed(service) else { return }
            if enabled { if !ollama.isRunning() { ollama.start() } } else { ollama.quit() }
            return
        }
        guard installed(service) else { return }
        if enabled {
            _ = runner.run(["enable", target(service.label)])
            if service.kind == .agent, !isLoaded(service.label) {
                _ = runner.run(["bootstrap", domain, plist(service.label)])
            }
        } else {
            if service.kind == .agent { _ = runner.run(["bootout", target(service.label)]) }
            _ = runner.run(["disable", target(service.label)])
        }
    }

    /// A toggle from Settings: persist first, so the watchdog never fights it.
    func setEnabled(_ service: BackgroundService, _ enabled: Bool) {
        store.write(store.read().setting(service.label, enabled: enabled))
        apply(service, enabled: enabled)
    }

    /// App launch: the shutdown is over; make reality match the toggles.
    func reconcile() {
        let file = store.read().with(shutdown: false)
        store.write(file)
        for service in services { apply(service, enabled: file.isEnabled(service.label)) }
    }

    /// Stops ORION's helpers. Toggles stay as they were, so reopening the app
    /// (reconcile) brings back everything that is on. The caller terminates the app.
    func fullShutdown() {
        store.write(store.read().with(shutdown: true))
        // The watchdog first: it would relaunch the app and the rest.
        if let watchdog = services.first(where: { $0.label == BackgroundService.watchdogLabel }), installed(watchdog) {
            _ = runner.run(["bootout", target(watchdog.label)])
        }
        for service in services where service.kind == .agent && service.label != BackgroundService.watchdogLabel && installed(service) {
            _ = runner.run(["bootout", target(service.label)])
        }
        if ollama.installed { ollama.quit() }
        phoneLink.terminateHelper()
    }
}

// MARK: Entry points

enum BackgroundServices {
    /// Every store mutation and launchctl sequence runs here, one at a time,
    /// so rapid toggles cannot lose each other's write to services.json.
    static let queue = DispatchQueue(label: "orion.background-services", qos: .userInitiated)

    static func setEnabled(_ controller: ServiceController = ServiceController(), _ service: BackgroundService,
                           _ enabled: Bool, completion: (() -> Void)? = nil) {
        queue.async {
            controller.setEnabled(service, enabled)
            completion?()
        }
    }

    static func reconcileAtLaunch() {
        queue.async { ServiceController().reconcile() }
    }

    /// Confirmation, then shutdown, then quit. Shared by Settings and the menu bar.
    @MainActor
    static func confirmFullShutdown() {
        let alert = NSAlert()
        alert.messageText = "Shut down ORION completely?"
        alert.informativeText = "This stops ORION and every background service, including the gateway, so a running focus session will be cut off. Opening ORION again starts the services that are switched on."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Full Shutdown")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        queue.async {
            ServiceController().fullShutdown()
            DispatchQueue.main.async { NSApplication.shared.terminate(nil) }
        }
    }
}
