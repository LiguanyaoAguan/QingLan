import SwiftUI
import AppKit
import ServiceManagement

@main
struct QingLanApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(store: appDelegate.store)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = MonitorStore()
    private var menuBarController: MenuBarController?
    private var settingsPanel: NSPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        menuBarController = MenuBarController(store: store) { [weak self] in
            self?.showSettings()
        }
        store.start()
    }

    private func showSettings() {
        if let settingsPanel {
            settingsPanel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 560),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        panel.title = "轻览设置"
        panel.contentMinSize = NSSize(width: 440, height: 520)
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.contentViewController = NSHostingController(rootView: SettingsView(store: store))
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        settingsPanel = panel
        NSApp.activate(ignoringOtherApps: true)
    }
}

@MainActor
final class MonitorStore: ObservableObject {
    @Published var snapshot = SystemSnapshot()
    @Published var history: [Double] = Array(repeating: 0, count: 60)
    @Published var isSettingsPresented = false
    @Published private(set) var launchAtLoginEnabled = false
    @Published var launchAtLoginError: String?

    @AppStorage("showNetwork") var showNetwork = true
    @AppStorage("showCPU") var showCPU = false
    @AppStorage("showMemory") var showMemory = true
    @AppStorage("showDisk") var showDisk = false
    @AppStorage("showBattery") var showBattery = false
    @AppStorage("refreshInterval") var refreshInterval = 2.0

    private let reader = SystemMetricsReader()
    private var timer: Timer?

    init() {
        refreshLaunchAtLoginStatus()
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginError = "设置失败：\(error.localizedDescription)"
        }
        refreshLaunchAtLoginStatus()
    }

    func start() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        timer?.tolerance = min(refreshInterval * 0.15, 0.5)
    }

    func refresh() {
        let value = reader.read()
        snapshot = value
        history.append(value.downloadBytesPerSecond)
        if history.count > 60 { history.removeFirst(history.count - 60) }
        NotificationCenter.default.post(name: .metricsUpdated, object: nil)
    }

    var diskUsage: Double {
        guard snapshot.diskTotalBytes > 0 else { return 0 }
        return 1 - Double(snapshot.diskFreeBytes) / Double(snapshot.diskTotalBytes)
    }
}

extension Notification.Name {
    static let metricsUpdated = Notification.Name("qinglan.metricsUpdated")
}

enum Format {
    static func speed(_ bytes: Double) -> String {
        if bytes >= 1_048_576 { return String(format: "%.1fM/s", bytes / 1_048_576) }
        if bytes >= 1024 { return String(format: "%.0fK/s", bytes / 1024) }
        return "0K/s"
    }

    static func bytes(_ value: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .memory)
    }

    static func disk(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }
}
