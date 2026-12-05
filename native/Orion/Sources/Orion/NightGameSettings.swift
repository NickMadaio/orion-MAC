import Foundation
import SwiftUI

/*
 Settings › Night & games (2026-11-11). Nick: "make the night time shut off stuff, as well as the game mode stuff, toggleable in settings".

 · Night lockdown is stored in ~/.openclaw/orion-controlled/toggles.json as {"bedtimeLock": Bool}; scripts/lib/toggles.mjs reads the same
   file, and orion-bedtime-shutdown / orion-sleep-nudge skip arming, nudging and re-locking while it is off. Missing file or key = on.
 · Game mode is the existing MouseController.autoPrep switch (close apps when a game opens), surfaced here so it isn't buried in Mouse.
 */
enum FeatureToggles {
    static var url: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".openclaw/orion-controlled/toggles.json")
    }

    static func read() -> [String: Bool] {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return object.compactMapValues { $0 as? Bool }
    }

    static func isOn(_ key: String) -> Bool { read()[key] ?? true }

    /// Writes a new copy of the file (other keys kept) atomically.
    static func set(_ key: String, _ value: Bool) {
        var next = read()
        next[key] = value
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONSerialization.data(withJSONObject: next, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: url, options: .atomic)
        } catch {
            OrionLog.write("[settings] could not save toggles.json: \(error.localizedDescription)")
        }
    }
}

struct NightGameSettings: View {
    @ObservedObject var mouse: MouseController
    @State private var bedtimeLock = FeatureToggles.isOn("bedtimeLock")

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            row("Lock the Mac at bedtime",
                detail: "At bedtime I close apps, lock the Mac, and re-lock it if you come back. Off: no lockdown, no relock nudges. Asking me to \"shut it all down\" still works.",
                isOn: Binding(get: { bedtimeLock }, set: { bedtimeLock = $0; FeatureToggles.set("bedtimeLock", $0) }))
            row("Get my Mac ready when a game opens",
                detail: "Game mode: closes browsers, launchers and background apps when a game starts. Off: games open and nothing is closed.",
                isOn: Binding(get: { mouse.autoPrep }, set: { mouse.setAutoPrep($0) }))
        }
        .onAppear { bedtimeLock = FeatureToggles.isOn("bedtimeLock") }
    }

    private func row(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(OrionTheme.text)
                Text(detail).font(OrionTheme.mono(10)).foregroundStyle(OrionTheme.textDim).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            ProjectRoundToggle(isOn: isOn)
        }
    }
}
