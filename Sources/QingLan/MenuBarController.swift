import SwiftUI
import AppKit

@MainActor
final class MenuBarController: NSObject {
    private let store: MonitorStore
    private let onShowSettings: () -> Void
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private var observer: NSObjectProtocol?
    private let metricsView = MenuBarMetricsView()

    init(store: MonitorStore, onShowSettings: @escaping () -> Void) {
        self.store = store
        self.onShowSettings = onShowSettings
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.image = nil
            button.title = ""
            button.target = self
            button.action = #selector(togglePopover)
            metricsView.frame = button.bounds
            metricsView.autoresizingMask = [.height]
            metricsView.setAccessibilityElement(true)
            metricsView.setAccessibilityLabel("轻览系统状态")
            button.addSubview(metricsView)
        }

        popover.behavior = .transient
        popover.animates = true
        let preferredHeight = Self.preferredPopoverHeight()
        popover.contentSize = NSSize(width: 380, height: preferredHeight)
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(
                store: store,
                preferredHeight: preferredHeight,
                onShowSettings: { [weak self] in
                    self?.popover.performClose(nil)
                    self?.onShowSettings()
                }
            )
        )

        observer = NotificationCenter.default.addObserver(forName: .metricsUpdated, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.updateTitle() }
        }
        updateTitle()
    }

    private static func preferredPopoverHeight() -> CGFloat {
        let availableHeight = NSScreen.main?.visibleFrame.height ?? 900
        return min(540, max(430, availableHeight * 0.68))
    }

    private func updateTitle() {
        metricsView.update(store: store)
        statusItem.length = metricsView.preferredWidth
        if let button = statusItem.button {
            metricsView.frame = button.bounds
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

@MainActor
private final class MenuBarMetricsView: NSView {
    private var networkText: (up: String, down: String)?
    private var metricTexts: [String] = []
    private(set) var preferredWidth: CGFloat = 34

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func update(store: MonitorStore) {
        networkText = store.showNetwork
            ? ("↑ \(Format.speed(store.snapshot.uploadBytesPerSecond))", "↓ \(Format.speed(store.snapshot.downloadBytesPerSecond))")
            : nil
        var values: [String] = []
        if store.showCPU { values.append("CPU \(Int(store.snapshot.cpuUsage * 100))%") }
        if store.showMemory { values.append("内存 \(Int(store.snapshot.memoryUsage * 100))%") }
        if store.showDisk { values.append("磁盘 \(Int(store.diskUsage * 100))%") }
        if store.showBattery, let battery = store.snapshot.batteryPercent { values.append("电池 \(battery)%") }
        metricTexts = values

        let singleAttributes: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)]
        var width: CGFloat = networkText == nil ? 8 : 52
        for text in values {
            width += ceil((text as NSString).size(withAttributes: singleAttributes).width) + 13
        }
        if networkText == nil && values.isEmpty { width = 38 }
        preferredWidth = width
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let color = NSColor.labelColor
        var x: CGFloat = 4

        if let networkText {
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 8.5, weight: .regular),
                .foregroundColor: color
            ]
            (networkText.up as NSString).draw(at: NSPoint(x: x, y: bounds.midY + 0.5), withAttributes: attributes)
            (networkText.down as NSString).draw(at: NSPoint(x: x, y: bounds.midY - 9.5), withAttributes: attributes)
            x += 52
        }

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular),
            .foregroundColor: color
        ]
        for (index, text) in metricTexts.enumerated() {
            if index > 0 || networkText != nil {
                NSColor.separatorColor.setFill()
                NSRect(x: x, y: 5, width: 1, height: max(bounds.height - 10, 8)).fill()
                x += 7
            }
            let size = (text as NSString).size(withAttributes: attributes)
            (text as NSString).draw(at: NSPoint(x: x, y: floor((bounds.height - size.height) / 2)), withAttributes: attributes)
            x += ceil(size.width) + 6
        }

        if networkText == nil && metricTexts.isEmpty {
            let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: color]
            ("轻览" as NSString).draw(at: NSPoint(x: 5, y: floor((bounds.height - 14) / 2)), withAttributes: attributes)
        }
    }
}
