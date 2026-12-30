import Darwin
import Foundation

/// Bytes per second.
nonisolated struct NetworkRate: Equatable, Sendable {
    var down = 0.0
    var up = 0.0
}

nonisolated struct InterfaceCounters: Equatable, Sendable {
    var received: UInt64
    var sent: UInt64

    /// macOS hands ordinary apps these counters modulo 4 GB, so a smaller value usually means a wrap.
    /// An implausibly large step means the interface was reset instead, and counts as nothing.
    static func delta(from old: UInt64, to new: UInt64) -> UInt64 {
        if new >= old { return new - old }
        let wrap: UInt64 = 1 << 32
        guard old < wrap else { return 0 }
        let step = new + wrap - old
        return step < wrap / 2 ? step : 0
    }
}

nonisolated struct NetworkSampler {
    private var previous: [String: InterfaceCounters] = [:]
    private var previousTime: ContinuousClock.Instant?

    /// Returns nil on the first call (there is nothing to compare against yet) or if the kernel call fails.
    mutating func sample() -> NetworkRate? {
        guard let current = Self.readCounters() else { return nil }
        let now = ContinuousClock.now
        defer {
            previous = current
            previousTime = now
        }
        guard let previousTime else { return nil }
        return Self.rate(from: previous, to: current, elapsed: (now - previousTime) / .seconds(1))
    }

    static func rate(from old: [String: InterfaceCounters], to new: [String: InterfaceCounters],
                     elapsed: Double) -> NetworkRate? {
        guard elapsed > 0 else { return nil }
        var down: UInt64 = 0, up: UInt64 = 0
        // An interface that has just appeared has no baseline, so it starts counting from the next sample.
        for (name, counters) in new {
            guard let before = old[name] else { continue }
            down += InterfaceCounters.delta(from: before.received, to: counters.received)
            up += InterfaceCounters.delta(from: before.sent, to: counters.sent)
        }
        return NetworkRate(down: Double(down) / elapsed, up: Double(up) / elapsed)
    }

    /// Physical interfaces only (Wi-Fi, Ethernet, tethering). VPN tunnels run over these,
    /// so including them would count the same traffic twice.
    private static func readCounters() -> [String: InterfaceCounters]? {
        var request: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard sysctl(&request, UInt32(request.count), nil, &length, nil, 0) == 0 else { return nil }
        // Room for an interface that appears between the two calls.
        length += 4096
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&request, UInt32(request.count), &buffer, &length, nil, 0) == 0 else { return nil }

        var result: [String: InterfaceCounters] = [:]
        buffer.withUnsafeBytes { bytes in
            var offset = 0
            while offset + MemoryLayout<if_msghdr>.size <= length {
                let header = bytes.loadUnaligned(fromByteOffset: offset, as: if_msghdr.self)
                guard header.ifm_msglen > 0 else { break }
                if Int32(header.ifm_type) == RTM_IFINFO2, offset + MemoryLayout<if_msghdr2>.size <= length {
                    let message = bytes.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                    if let name = interfaceName(UInt32(message.ifm_index)), name.hasPrefix("en") {
                        result[name] = InterfaceCounters(received: message.ifm_data.ifi_ibytes,
                                                         sent: message.ifm_data.ifi_obytes)
                    }
                }
                offset += Int(header.ifm_msglen)
            }
        }
        return result
    }

    private static func interfaceName(_ index: UInt32) -> String? {
        withUnsafeTemporaryAllocation(of: CChar.self, capacity: Int(IF_NAMESIZE)) { buffer in
            guard let base = buffer.baseAddress, if_indextoname(index, base) != nil else { return nil }
            return String(cString: base)
        }
    }
}
