import SwiftUI

@MainActor
final class BackgroundServicesModel: ObservableObject {
    @Published private(set) var statuses: [String: ServiceStatus] = [:]
    @Published private(set) var file = ServicesStore.live.read()
    let ticker = RefreshTicker(interval: 5)
    private var watch: Any?

    init() {
        refresh()
        watch = ticker.$tick.sink { [weak self] _ in self?.refresh() }
    }

    var onCount: Int { BackgroundService.all.filter { file.isEnabled($0.label) && statuses[$0.label] != .notInstalled }.count }
    var installedCount: Int { BackgroundService.all.filter { statuses[$0.label] != .notInstalled }.count }

    func refresh() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let controller = ServiceController()
            let next = Dictionary(uniqueKeysWithValues: BackgroundService.all.map { ($0.label, controller.status($0)) })
            let file = controller.store.read()
            DispatchQueue.main.async {
                guard let self else { return }
                if next != self.statuses { self.statuses = next }
                if file != self.file { self.file = file }
            }
        }
    }

    func set(_ service: BackgroundService, enabled: Bool) {
        file = file.setting(service.label, enabled: enabled)
        BackgroundServices.setEnabled(ServiceController(), service, enabled) { [weak self] in
            DispatchQueue.main.async { self?.refresh() }
        }
    }
}

/// Settings > Background services: plain rows and hairlines, no cards.
struct BackgroundServicesView: View {
    @ObservedObject var model: BackgroundServicesModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(BackgroundService.all.enumerated()), id: \.element.id) { index, service in
                if index > 0 { Rectangle().fill(OrionTheme.line).frame(height: 1) }
                row(service).padding(.vertical, 10)
            }
            Rectangle().fill(OrionTheme.line).frame(height: 1)
            shutdown.padding(.top, 14)
        }
    }

    private func row(_ service: BackgroundService) -> some View {
        let status = model.statuses[service.label] ?? .stopped
        let installed = status != .notInstalled
        let enabled = model.file.isEnabled(service.label)
        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(service.name).font(.system(size: 13)).foregroundStyle(OrionTheme.text)
                    Circle().fill(color(status)).frame(width: 6, height: 6)
                    Text(label(status, service)).font(OrionTheme.mono(9.5)).foregroundStyle(OrionTheme.textDim)
                }
                Text(service.detail)
                    .font(.system(size: 10)).foregroundStyle(OrionTheme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
                if let warning = service.warning, !enabled {
                    Text(warning).font(OrionTheme.mono(10)).foregroundStyle(OrionTheme.orange)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { enabled && installed }, set: { model.set(service, enabled: $0) }))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(OrionTheme.accent)
                .disabled(!installed)
        }
    }

    private var shutdown: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { BackgroundServices.confirmFullShutdown() } label: {
                Text("Full shutdown")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OrionTheme.red)
            }
            .buttonStyle(.plain)
            Text("Stops ORION and every background service. Opening ORION again starts the ones that are on.")
                .font(.system(size: 10)).foregroundStyle(OrionTheme.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func color(_ status: ServiceStatus) -> Color {
        switch status {
        case .running: return OrionTheme.green
        case .stopped: return OrionTheme.orange
        case .notInstalled: return OrionTheme.textDim
        }
    }

    private func label(_ status: ServiceStatus, _ service: BackgroundService) -> String {
        switch status {
        case .notInstalled: return "not installed"
        case .running: return service.kind == .dashboard ? "on" : "running"
        case .stopped: return service.kind == .dashboard ? "off" : "stopped"
        }
    }
}
