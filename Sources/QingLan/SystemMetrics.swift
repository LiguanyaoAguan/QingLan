import Foundation
import Darwin
import IOKit.ps

struct SystemSnapshot: Sendable {
    var downloadBytesPerSecond: Double = 0
    var uploadBytesPerSecond: Double = 0
    var sessionDownloadedBytes: UInt64 = 0
    var sessionUploadedBytes: UInt64 = 0
    var cpuUsage: Double = 0
    var memoryUsage: Double = 0
    var memoryUsedBytes: UInt64 = 0
    var memoryTotalBytes: UInt64 = ProcessInfo.processInfo.physicalMemory
    var diskFreeBytes: Int64 = 0
    var diskTotalBytes: Int64 = 0
    var batteryPercent: Int? = nil
    var isCharging = false
}

final class SystemMetricsReader: @unchecked Sendable {
    private var previousNetwork: (received: UInt64, sent: UInt64, date: Date)?
    private var initialNetwork: (received: UInt64, sent: UInt64)?
    private var previousCPU: (used: UInt64, total: UInt64)?
    private var sampleCount = 0
    private var cachedDisk: (free: Int64, total: Int64) = (0, 0)
    private var cachedBattery: (percent: Int?, charging: Bool) = (nil, false)

    func read() -> SystemSnapshot {
        sampleCount += 1
        var snapshot = SystemSnapshot()
        readNetwork(into: &snapshot)
        readCPU(into: &snapshot)
        readMemory(into: &snapshot)
        if sampleCount == 1 || sampleCount.isMultiple(of: 15) {
            refreshDiskCache()
            refreshBatteryCache()
        }
        snapshot.diskFreeBytes = cachedDisk.free
        snapshot.diskTotalBytes = cachedDisk.total
        snapshot.batteryPercent = cachedBattery.percent
        snapshot.isCharging = cachedBattery.charging
        return snapshot
    }

    private func readNetwork(into snapshot: inout SystemSnapshot) {
        var addresses: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addresses) == 0, let first = addresses else { return }
        defer { freeifaddrs(addresses) }

        var received: UInt64 = 0
        var sent: UInt64 = 0
        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let current = pointer {
            let interface = current.pointee
            if interface.ifa_addr.pointee.sa_family == UInt8(AF_LINK),
               (interface.ifa_flags & UInt32(IFF_LOOPBACK)) == 0,
               let data = interface.ifa_data?.assumingMemoryBound(to: if_data.self) {
                received += UInt64(data.pointee.ifi_ibytes)
                sent += UInt64(data.pointee.ifi_obytes)
            }
            pointer = interface.ifa_next
        }

        let now = Date()
        if initialNetwork == nil { initialNetwork = (received, sent) }
        if let initialNetwork {
            snapshot.sessionDownloadedBytes = received >= initialNetwork.received ? received - initialNetwork.received : 0
            snapshot.sessionUploadedBytes = sent >= initialNetwork.sent ? sent - initialNetwork.sent : 0
        }
        if let previousNetwork {
            let interval = max(now.timeIntervalSince(previousNetwork.date), 0.1)
            snapshot.downloadBytesPerSecond = Double(received >= previousNetwork.received ? received - previousNetwork.received : 0) / interval
            snapshot.uploadBytesPerSecond = Double(sent >= previousNetwork.sent ? sent - previousNetwork.sent : 0) / interval
        }
        previousNetwork = (received, sent, now)
    }

    private func readCPU(into snapshot: inout SystemSnapshot) {
        var ticks = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &ticks) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        let user = UInt64(ticks.cpu_ticks.0)
        let system = UInt64(ticks.cpu_ticks.1)
        let idle = UInt64(ticks.cpu_ticks.2)
        let nice = UInt64(ticks.cpu_ticks.3)
        let used = user + system + nice
        let total = used + idle
        if let previousCPU, total > previousCPU.total {
            let usedDelta = used - previousCPU.used
            let totalDelta = total - previousCPU.total
            snapshot.cpuUsage = totalDelta == 0 ? 0 : Double(usedDelta) / Double(totalDelta)
        }
        previousCPU = (used, total)
    }

    private func readMemory(into snapshot: inout SystemSnapshot) {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        var rawPageSize: vm_size_t = 0
        guard host_page_size(mach_host_self(), &rawPageSize) == KERN_SUCCESS else { return }
        let pageSize = UInt64(rawPageSize)
        let active = UInt64(stats.active_count) * pageSize
        let wired = UInt64(stats.wire_count) * pageSize
        let compressed = UInt64(stats.compressor_page_count) * pageSize
        let used = active + wired + compressed
        snapshot.memoryUsedBytes = used
        snapshot.memoryUsage = min(Double(used) / Double(snapshot.memoryTotalBytes), 1)
    }

    private func refreshDiskCache() {
        guard let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) else { return }
        cachedDisk.free = values.volumeAvailableCapacityForImportantUsage ?? 0
        cachedDisk.total = Int64(values.volumeTotalCapacity ?? 0)
    }

    private func refreshBatteryCache() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for source in list {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int,
                  maximum > 0 else { continue }
            cachedBattery.percent = Int((Double(current) / Double(maximum) * 100).rounded())
            cachedBattery.charging = description[kIOPSIsChargingKey] as? Bool ?? false
            break
        }
    }
}
