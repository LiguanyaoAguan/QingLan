import SwiftUI
import AppKit

struct PopoverView: View {
    @ObservedObject var store: MonitorStore
    let preferredHeight: CGFloat
    let onShowSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 16) {
                    networkCard
                    resourceCard
                    footer
                }
                .padding(16)
            }
        }
        .frame(width: 380, height: preferredHeight)
        .background(.thinMaterial)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color(red: 0.29, green: 0.78, blue: 0.86))
                .frame(width: 32, height: 32)
                .background(Color(red: 0.29, green: 0.78, blue: 0.86).opacity(0.13), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("轻览").font(.system(size: 14, weight: .semibold))
                Text("Mac 状态实时更新").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Button { store.refresh() } label: { Image(systemName: "arrow.clockwise") }
                .buttonStyle(.plain)
            Button(action: onShowSettings) { Image(systemName: "gearshape") }
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(.regularMaterial)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var networkCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("当前网络", systemImage: "arrow.up.arrow.down")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 0.29, green: 0.78, blue: 0.86))
            HStack(spacing: 12) {
                metric("下载", Format.speed(store.snapshot.downloadBytesPerSecond), "arrow.down", .teal)
                Divider().frame(height: 38)
                metric("上传", Format.speed(store.snapshot.uploadBytesPerSecond), "arrow.up", .orange)
            }
            Divider()
            HStack {
                Text("本次累计").foregroundStyle(.secondary)
                Spacer()
                Text("下载 \(Format.bytes(store.snapshot.sessionDownloadedBytes)) · 上传 \(Format.bytes(store.snapshot.sessionUploadedBytes))")
                    .monospacedDigit()
            }
            .font(.system(size: 11))
        }
        .cardStyle()
    }

    private var resourceCard: some View {
        VStack(spacing: 0) {
            resourceRow("CPU", "cpu", "\(Int(store.snapshot.cpuUsage * 100))%", color: cpuColor)
            Divider().padding(.leading, 30)
            resourceRow("内存", "memorychip", "\(Int(store.snapshot.memoryUsage * 100))% · \(Format.bytes(store.snapshot.memoryUsedBytes))/\(Format.bytes(store.snapshot.memoryTotalBytes))", color: memoryColor)
            Divider().padding(.leading, 30)
            resourceRow("磁盘", "internaldrive", "剩余 \(Format.disk(store.snapshot.diskFreeBytes))", color: diskColor)
            if let battery = store.snapshot.batteryPercent {
                Divider().padding(.leading, 30)
                resourceRow("电池", store.snapshot.isCharging ? "battery.100.bolt" : "battery.75", "\(battery)%", color: batteryColor)
            }
        }
        .cardStyle()
    }

    private var footer: some View {
        HStack {
            Text("数据仅在本机处理").font(.system(size: 11)).foregroundStyle(.secondary)
            Spacer()
            Button("退出") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
        }
    }

    private func metric(_ title: String, _ value: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 11)).foregroundStyle(.secondary)
                Text(value).font(.system(size: 18, weight: .semibold, design: .rounded)).monospacedDigit()
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func resourceRow(_ title: String, _ icon: String, _ value: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).frame(width: 20).foregroundStyle(color)
            Text(title).font(.system(size: 12, weight: .medium))
            Spacer()
            Text(value).font(.system(size: 12, design: .rounded)).monospacedDigit().foregroundStyle(.secondary)
        }.frame(height: 42)
    }

    private var cpuColor: Color {
        store.snapshot.cpuUsage >= 0.9 ? .red : store.snapshot.cpuUsage >= 0.7 ? .orange : .purple
    }

    private var memoryColor: Color {
        store.snapshot.memoryUsage >= 0.9 ? .red : store.snapshot.memoryUsage >= 0.78 ? .orange : .mint
    }

    private var diskColor: Color {
        let freeRatio = 1 - store.diskUsage
        return freeRatio <= 0.1 ? .red : freeRatio <= 0.2 ? .orange : .blue
    }

    private var batteryColor: Color {
        guard let value = store.snapshot.batteryPercent else { return .green }
        return value <= 10 ? .red : value <= 20 ? .orange : .green
    }
}

private extension View {
    func cardStyle() -> some View {
        padding(16)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.09)))
    }
}

struct SettingsView: View {
    @ObservedObject var store: MonitorStore

    var body: some View {
        Form {
            Section("通用") {
                Toggle("登录时自动启动轻览", isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLogin($0) }
                ))
                if let message = store.launchAtLoginError {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            Section("菜单栏显示") {
                Toggle("实时网速（上传与下载）", isOn: $store.showNetwork)
                Toggle("CPU 使用率", isOn: $store.showCPU)
                Toggle("内存使用率", isOn: $store.showMemory)
                Toggle("磁盘使用率", isOn: $store.showDisk)
                Toggle("电池电量", isOn: $store.showBattery)
            }
            Section("刷新频率") {
                Picker("间隔", selection: $store.refreshInterval) {
                    Text("1 秒").tag(1.0)
                    Text("2 秒").tag(2.0)
                    Text("5 秒").tag(5.0)
                }
                .pickerStyle(.segmented)
            }
            Section("关于") {
                LabeledContent("应用", value: "轻览")
                LabeledContent("版本", value: appVersion)
                Text("一款轻量、安静的 Mac 状态栏监控工具。所有系统数据仅在本机读取与展示。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 440, height: 500)
        .onAppear { store.refreshLaunchAtLoginStatus() }
        .onDisappear { store.start() }
        .onChange(of: store.showNetwork) { _, _ in store.refresh() }
        .onChange(of: store.showCPU) { _, _ in store.refresh() }
        .onChange(of: store.showMemory) { _, _ in store.refresh() }
        .onChange(of: store.showDisk) { _, _ in store.refresh() }
        .onChange(of: store.showBattery) { _, _ in store.refresh() }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version)（\(build)）"
    }
}
