import AppKit
import MouseKit

/// The status-bar presence. Orion has no Dock icon and no main window, so this
/// menu is the only always-available surface — it carries the panel toggle, the
/// two reachability readouts, and the escape hatches.
final class MenuBarController: NSObject, NSMenuDelegate {

    private let state: AppState
    private let onTogglePanel: () -> Void
    private let onOpenPreferences: () -> Void
    private let onToggleTodoFloat: () -> Void
    private let todoFloatItem = NSMenuItem(title: "Float To-dos", action: nil, keyEquivalent: "")

    private var statusItem: NSStatusItem?
    private let menu = NSMenu()
    private var menuStatusTimer: Timer?

    private let toggleItem = NSMenuItem(title: "Show Orion", action: nil, keyEquivalent: "o")
    private let gatewayItem = NSMenuItem(title: "Gateway: checking…", action: nil, keyEquivalent: "")
    private let voiceItem = NSMenuItem(title: "Voice: checking…", action: nil, keyEquivalent: "")
    /// The on/off switch for push-to-talk. Titled with its state, like the rest of the menu.
    private let talkItem = NSMenuItem(title: "Push to talk: on", action: nil, keyEquivalent: "")
    /// Only visible when push-to-talk is on but Accessibility is missing.
    private let talkFixItem = NSMenuItem(title: "Push to talk: grant Accessibility…", action: nil, keyEquivalent: "")
    /// The providers that are ACTUALLY serving, not the ones configured.
    private let providerItem = NSMenuItem(title: "Providers: checking…", action: nil, keyEquivalent: "")
    /// Hands-free listening. A checkbox rather than a status readout: this is
    /// the one setting a person changes situationally — on at the desk, off in
    /// a meeting — and burying it in Preferences would mean it is never used.
    private let wakeItem = NSMenuItem(title: "Listen for “Orion”", action: nil, keyEquivalent: "")

    /// Left-click on the status item. Set by `AppDelegate`.
    var onToggleTextWindow: (() -> Void)?
    /// Set by AppDelegate. Optional because the menu is built before the
    /// updater has started, and a menu item that does nothing for the first
    /// thirty seconds is better than a launch that waits for the network.
    var onCheckForUpdates: (() -> Void)?
    /// Opens the mouse setup popup (same path as orion://mouse-setup). Set by AppDelegate.
    var onOpenMouseSetup: (() -> Void)?
    var onTypeToOrion: (() -> Void)?

    init(state: AppState,
         onTogglePanel: @escaping () -> Void,
         onToggleTodoFloat: @escaping () -> Void = {},
         onOpenPreferences: @escaping () -> Void) {
        self.state = state
        self.onTogglePanel = onTogglePanel
        self.onOpenPreferences = onOpenPreferences
        self.onToggleTodoFloat = onToggleTodoFloat
        super.init()
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = MenuBarController.statusImage()
        item.button?.toolTip = "Orion"

        menu.delegate = self
        // We drive enablement by hand; auto-enabling would fight the
        // "Push to talk" rows.
        menu.autoenablesItems = false

        toggleItem.target = self
        toggleItem.action = #selector(togglePanel)
        menu.addItem(toggleItem)
        todoFloatItem.target = self
        todoFloatItem.action = #selector(toggleTodoFloat)
        menu.addItem(todoFloatItem)

        menu.addItem(.separator())

        gatewayItem.isEnabled = false
        voiceItem.isEnabled = false
        menu.addItem(gatewayItem)
        menu.addItem(voiceItem)
        providerItem.isEnabled = false
        menu.addItem(providerItem)

        talkItem.target = self
        talkItem.action = #selector(togglePushToTalk)
        menu.addItem(talkItem)
        talkFixItem.target = self
        talkFixItem.action = #selector(fixPushToTalk)
        menu.addItem(talkFixItem)

        menu.addItem(.separator())

        wakeItem.target = self
        wakeItem.action = #selector(toggleWakeWord)
        menu.addItem(wakeItem)

        menu.addItem(.separator())

        let typeItem = NSMenuItem(title: MouseSetupEntry.typeMenuTitle, action: #selector(openTypeToOrion), keyEquivalent: "")
        typeItem.target = self
        menu.addItem(typeItem)

        let mouseSetup = NSMenuItem(title: MouseSetupEntry.menuTitle, action: #selector(openMouseSetup), keyEquivalent: "")
        mouseSetup.target = self
        menu.addItem(mouseSetup)

        let updates = NSMenuItem(title: "Check for Updates…",
                                 action: #selector(checkForUpdates), keyEquivalent: "")
        updates.target = self
        menu.addItem(updates)

        let preferences = NSMenuItem(title: "Preferences…", action: #selector(openPreferences), keyEquivalent: ",")
        preferences.target = self
        menu.addItem(preferences)

        let shutdown = NSMenuItem(title: "Full Shutdown…", action: #selector(fullShutdown), keyEquivalent: "")
        shutdown.target = self
        menu.addItem(shutdown)

        let quit = NSMenuItem(title: "Quit Orion", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        // Deliberately NOT `item.menu = menu`.
        //
        // Assigning a menu makes every click open it, which costs the most
        // valuable target on the screen: one click on the menu bar should put a
        // caret in front of you, not present a list of things to read. So the
        // button gets an action instead, and the menu is attached only for the
        // instant a right-click needs it (see `statusClicked`).
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        statusItem = item
        refresh()
    }

    /// Left-click opens the text window; right-click (or control-click, which
    /// is the same gesture on a trackpad) opens the menu.
    @objc private func statusClicked() {
        let event = NSApp.currentEvent
        let wantsMenu = event.map { ev in
            ev.type == .rightMouseUp || ev.modifierFlags.contains(.control)
        } ?? false

        guard let item = statusItem else { return }

        if wantsMenu {
            // The documented way to show a status menu on demand: attach it,
            // re-send the click so AppKit positions and tracks it correctly,
            // then detach so the next left-click reaches our action again.
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else {
            onToggleTextWindow?()
        }
    }

    // MARK: Menu

    func menuWillOpen(_ menu: NSMenu) {
        state.refreshStatus()
        state.refreshPermissions()
        refresh()
        menuStatusTimer?.invalidate()
        // Menu tracking uses a different run-loop mode. Keep both recovery
        // observations and the 20-second evidence expiry visible while open.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        menuStatusTimer = timer
        RunLoop.main.add(timer, forMode: .common)
        RunLoop.main.add(timer, forMode: .eventTracking)
    }

    func menuDidClose(_ menu: NSMenu) {
        menuStatusTimer?.invalidate()
        menuStatusTimer = nil
    }

    deinit { menuStatusTimer?.invalidate() }

    func refresh(panelVisible: Bool? = nil) {
        if let panelVisible {
            toggleItem.title = panelVisible ? "Hide Orion" : "Show Orion"
        }
        todoFloatItem.state = state.todoFloat.isPoppedOut ? .on : .off
        gatewayItem.title = state.gatewayAvailability.title
        voiceItem.title = state.voiceUp
            ? "Voice: daemon reachable"
            : "Voice: daemon not running (built-in voice will be used)"
        providerItem.title = "Providers: \(state.voiceSummary)"
        let talk = state.pushToTalk
        talkItem.title = talk.enabled ? "Push to talk: on (\(talk.keyLabel))" : "Push to talk: off"
        talkItem.state = talk.enabled ? .on : .off
        talkItem.isEnabled = true
        talkFixItem.isHidden = !(talk.enabled && !state.accessibilityTrusted)
        wakeItem.state = state.wakeWordEnabled ? .on : .off
        // Say the cost out loud, where the switch is. Hands-free means the
        // microphone session stays open, and on Bluetooth headphones an open
        // microphone is what forces the headset audio profile — the thing that
        // makes music sound thin. Better to read that here than to rediscover
        // it as a mystery a week from now.
        wakeItem.toolTip = state.wakeWordEnabled
            ? "Orion is holding the microphone open. On Bluetooth headphones this can lower playback quality."
            : "Wake on hearing your name. Holds the microphone open, which can lower Bluetooth playback quality."
    }

    // MARK: Actions

    @objc private func toggleTodoFloat() { onToggleTodoFloat() }

    @objc private func togglePanel() {
        onTogglePanel()
    }

    @objc private func togglePushToTalk() {
        var next = state.pushToTalk
        next.enabled.toggle()
        state.pushToTalk = next
        refresh()
    }

    @objc private func fixPushToTalk() {
        state.requestAccessibility()
    }

    /// `AppState` may refuse — no microphone permission, no on-device
    /// recogniser — and it says so by setting the flag back to false. Reading
    /// the flag again rather than the click is what keeps the checkmark honest.
    @objc private func toggleWakeWord() {
        state.wakeWordEnabled.toggle()
        refresh()
    }

    /// Asking explicitly always checks, even mid-session — see UpdateController.
    @objc private func checkForUpdates() {
        onCheckForUpdates?()
    }

    @objc private func openTypeToOrion() {
        onTypeToOrion?()
    }

    @objc private func openMouseSetup() {
        onOpenMouseSetup?()
    }

    @objc private func openPreferences() {
        onOpenPreferences()
    }

    @MainActor @objc private func fullShutdown() {
        BackgroundServices.confirmFullShutdown()
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: Icon

    /// SF Symbol when the system has one, otherwise a hand-drawn ring — the app
    /// should never launch with a blank slot in the menu bar.
    private static func statusImage() -> NSImage {
        if let symbol = NSImage(systemSymbolName: "circle.hexagongrid.fill",
                                accessibilityDescription: "Orion") {
            symbol.isTemplate = true
            return symbol
        }
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            let outer = NSBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2))
            outer.lineWidth = 1.3
            NSColor.labelColor.setStroke()
            outer.stroke()
            let core = NSBezierPath(ovalIn: rect.insetBy(dx: 6, dy: 6))
            NSColor.labelColor.setFill()
            core.fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
