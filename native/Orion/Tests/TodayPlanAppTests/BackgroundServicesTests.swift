import XCTest
@testable import Orion

private final class FakeRunner: LaunchctlRunning {
    var calls: [[String]] = []
    var loaded: Set<String> = []   // labels `print` succeeds for
    func run(_ arguments: [String]) -> Int32 {
        calls.append(arguments)
        if arguments.first == "print" {
            return loaded.contains(String(arguments[1].split(separator: "/").last ?? "")) ? 0 : 1
        }
        return 0
    }
}

private final class FakePhone: PhoneLinkControlling {
    var events: [String] = []
    func enable() { events.append("enable") }
    func disable() { events.append("disable") }
    func terminateHelper() { events.append("terminate") }
}

private final class FakeOllama: AppControlling {
    var installed = true
    var running = false
    var events: [String] = []
    func isRunning() -> Bool { running }
    func start() { events.append("start") }
    func quit() { events.append("quit") }
}

final class BackgroundServicesTests: XCTestCase {
    private var dir: URL!
    private var agents: URL!
    private var runner: FakeRunner!
    private var phone: FakePhone!
    private var ollama: FakeOllama!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("bgsvc-\(UUID().uuidString)")
        agents = dir.appendingPathComponent("LaunchAgents")
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        for s in BackgroundService.all where s.kind == .agent || s.kind == .dashboard {
            try Data().write(to: agents.appendingPathComponent("\(s.label).plist"))
        }
        runner = FakeRunner()
        phone = FakePhone()
        ollama = FakeOllama()
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    private var store: ServicesStore { ServicesStore(url: dir.appendingPathComponent("ctl/services.json")) }

    private func controller() -> ServiceController {
        ServiceController(runner: runner, store: store, phoneLink: phone, ollama: ollama, launchAgentsDir: agents, uid: 501)
    }

    private func calls(_ verb: String) -> [String] { runner.calls.filter { $0.first == verb }.map { $0.dropFirst().joined(separator: " ") } }

    func testMissingFileMeansEverythingOnAndNoShutdown() {
        let file = store.read()
        XCTAssertEqual(file.disabled, [])
        XCTAssertFalse(file.shutdown)
        XCTAssertTrue(file.isEnabled("ai.openclaw.gateway"))
    }

    func testRoundtripPreservesFieldsAndStamps() {
        let file = ServicesFile().setting("com.nickmadaio.orion.link", enabled: false).with(shutdown: true)
        XCTAssertTrue(store.write(file, now: Date(timeIntervalSince1970: 0)))
        let back = store.read()
        XCTAssertEqual(back.disabled, ["com.nickmadaio.orion.link"])
        XCTAssertTrue(back.shutdown)
        XCTAssertEqual(back.version, 1)
        XCTAssertEqual(back.updatedAt, "1970-01-01T00:00:00Z")
    }

    func testReconcileEnablesAndBootstrapsOnServicesThatAreNotLoaded() {
        controller().reconcile()
        XCTAssertTrue(calls("enable").contains("gui/501/ai.openclaw.gateway"))
        XCTAssertTrue(calls("bootstrap").contains("gui/501 \(agents.path)/ai.openclaw.gateway.plist"))
        XCTAssertEqual(phone.events, ["enable"])
    }

    func testReconcileDoesNotBootstrapLoadedService() {
        runner.loaded = ["ai.openclaw.gateway"]
        controller().reconcile()
        XCTAssertFalse(calls("bootstrap").contains { $0.hasSuffix("ai.openclaw.gateway.plist") })
    }

    func testReconcileNeverBootstrapsDashboard() {
        controller().reconcile()
        XCTAssertTrue(calls("enable").contains("gui/501/com.nickmadaio.orion.dashboard"))
        XCTAssertFalse(calls("bootstrap").contains { $0.contains("dashboard") })
    }

    func testReconcileBootsOutAndDisablesOffServices() {
        store.write(ServicesFile().setting("com.nickmadaio.orion.tts", enabled: false).setting("com.nickmadaio.orion.link", enabled: false))
        controller().reconcile()
        XCTAssertTrue(calls("bootout").contains("gui/501/com.nickmadaio.orion.tts"))
        XCTAssertTrue(calls("disable").contains("gui/501/com.nickmadaio.orion.tts"))
        XCTAssertFalse(calls("enable").contains("gui/501/com.nickmadaio.orion.tts"))
        XCTAssertEqual(phone.events, ["disable"])
    }

    func testReconcileSkipsServiceWithoutPlist() throws {
        try FileManager.default.removeItem(at: agents.appendingPathComponent("com.nickmadaio.orion.remote.plist"))
        controller().reconcile()
        XCTAssertFalse(runner.calls.contains { $0.contains { $0.contains("orion.remote") } })
    }

    func testLaunchReconcileClearsShutdown() {
        store.write(ServicesFile().with(shutdown: true))
        controller().reconcile()
        XCTAssertFalse(store.read().shutdown)
    }

    func testFullShutdownStopsWatchdogFirstSkipsDashboardKeepsToggles() {
        store.write(ServicesFile().setting("com.nickmadaio.orion.tts", enabled: false))
        controller().fullShutdown()
        XCTAssertEqual(runner.calls.first, ["bootout", "gui/501/com.nickmadaio.orion.watchdog"])
        XCTAssertTrue(runner.calls.allSatisfy { $0.first == "bootout" })
        XCTAssertFalse(calls("bootout").contains { $0.contains("dashboard") })
        XCTAssertTrue(calls("bootout").contains("gui/501/ai.openclaw.gateway"))
        XCTAssertEqual(phone.events, ["terminate"])
        let file = store.read()
        XCTAssertTrue(file.shutdown)
        XCTAssertEqual(file.disabled, ["com.nickmadaio.orion.tts"])
    }

    func testSetEnabledPersistsToggle() {
        let gateway = BackgroundService.all[0]
        controller().setEnabled(gateway, false)
        XCTAssertEqual(store.read().disabled, [gateway.label])
        XCTAssertEqual(runner.calls.map { $0.first }, ["bootout", "disable"])
    }

    func testTolerantDecodeHonoursDisabledWhenOtherKeysMissing() throws {
        let url = store.url
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(#"{"disabled":["ai.openclaw.gateway"]}"#.utf8).write(to: url)
        let file = store.read()
        XCTAssertEqual(file.disabled, ["ai.openclaw.gateway"])
        XCTAssertFalse(file.shutdown)
        XCTAssertEqual(file.version, 1)
    }

    func testTwoQueuedTogglesBothPersist() {
        let c = controller()
        let a = BackgroundService.all[1], b = BackgroundService.all[2]
        BackgroundServices.setEnabled(c, a, false)
        BackgroundServices.setEnabled(c, b, false)
        BackgroundServices.queue.sync {}
        XCTAssertEqual(Set(store.read().disabled), [a.label, b.label])
    }

    func testFullShutdownNeverDisablesAndKeepsDisabled() {
        store.write(ServicesFile().setting("com.nickmadaio.orion.remote", enabled: false))
        controller().fullShutdown()
        XCTAssertTrue(calls("disable").isEmpty)
        XCTAssertEqual(store.read().disabled, ["com.nickmadaio.orion.remote"])
    }

    func testFullShutdownQuitsOllamaAfterWatchdogBootout() {
        controller().fullShutdown()
        XCTAssertEqual(ollama.events, ["quit"])
        XCTAssertEqual(runner.calls.first, ["bootout", "gui/501/com.nickmadaio.orion.watchdog"])
    }

    func testReconcileOpensOllamaWhenOnAndNotRunning() {
        controller().reconcile()
        XCTAssertEqual(ollama.events, ["start"])
    }

    func testReconcileLeavesRunningOllamaAloneAndQuitsWhenOff() {
        ollama.running = true
        controller().reconcile()
        XCTAssertEqual(ollama.events, [])
        store.write(ServicesFile().setting(OllamaApp.label, enabled: false))
        controller().reconcile()
        XCTAssertEqual(ollama.events, ["quit"])
    }
}
