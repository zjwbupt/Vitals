import Darwin
import Foundation

/// The kernel's own verdict, the same one Activity Monitor colours its graph with.
nonisolated enum PressureLevel: Int, Sendable {
    case normal = 1
    case warning = 2
    case critical = 4
}

nonisolated struct MemorySnapshot: Equatable, Sendable {
    var pressure = 0.0
    var level = PressureLevel.normal
    var total: UInt64 = 0
    var app: UInt64 = 0
    var wired: UInt64 = 0
    var compressed: UInt64 = 0
    var cached: UInt64 = 0
    var swapUsed: UInt64 = 0

    var used: UInt64 { app + wired + compressed }
}

nonisolated struct MemorySampler {
    private let host = mach_host_self()
    private let total = ProcessInfo.processInfo.physicalMemory

    func sample() -> MemorySnapshot? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let status = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }

        var pageSize: vm_size_t = 0
        host_page_size(host, &pageSize)

        var snapshot = Self.breakdown(stats, pageSize: UInt64(pageSize), total: total)
        if let available: Int32 = sysctl("kern.memorystatus_level") {
            snapshot.pressure = min(max(1 - Double(available) / 100, 0), 1)
        }
        if let level: Int32 = sysctl("kern.memorystatus_vm_pressure_level") {
            snapshot.level = PressureLevel(rawValue: Int(level)) ?? .normal
        }
        if let swap: xsw_usage = sysctl("vm.swapusage") {
            snapshot.swapUsed = swap.xsu_used
        }
        return snapshot
    }

    /// Splits physical memory into the categories Activity Monitor shows.
    static func breakdown(_ stats: vm_statistics64, pageSize: UInt64, total: UInt64) -> MemorySnapshot {
        let purgeable = UInt64(stats.purgeable_count)
        let anonymous = UInt64(stats.internal_page_count)
        return MemorySnapshot(
            total: total,
            app: (anonymous > purgeable ? anonymous - purgeable : 0) * pageSize,
            wired: UInt64(stats.wire_count) * pageSize,
            compressed: UInt64(stats.compressor_page_count) * pageSize,
            cached: (UInt64(stats.external_page_count) + purgeable) * pageSize)
    }

    private func sysctl<T: BitwiseCopyable>(_ name: String) -> T? {
        withUnsafeTemporaryAllocation(of: T.self, capacity: 1) { buffer in
            var size = MemoryLayout<T>.size
            guard sysctlbyname(name, buffer.baseAddress, &size, nil, 0) == 0,
                  size == MemoryLayout<T>.size else { return nil }
            return buffer[0]
        }
    }
}
