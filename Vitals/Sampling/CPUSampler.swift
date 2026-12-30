@preconcurrency import Darwin
import Foundation
import IOKit

/// Share of time spent in each state, 0...1.
nonisolated struct CPULoad: Equatable, Sendable {
    var user = 0.0
    var system = 0.0
    var total: Double { user + system }
}

nonisolated struct CoreLoad: Identifiable, Equatable, Sendable {
    let id: Int
    /// Cluster letter reported by the hardware ("E", "P", …); empty when unknown.
    let cluster: String
    let load: Double
}

nonisolated struct CPUSnapshot: Equatable, Sendable {
    var load = CPULoad()
    var cores: [CoreLoad] = []
    var loadAverage = 0.0
}

/// Cumulative scheduler ticks for one core. The kernel counters are 32-bit and wrap.
nonisolated struct CPUTicks: Equatable, Sendable {
    var user: UInt32 = 0
    var system: UInt32 = 0
    var idle: UInt32 = 0
    var nice: UInt32 = 0

    func delta(since old: CPUTicks) -> (user: Double, system: Double, idle: Double) {
        (Double(user &- old.user) + Double(nice &- old.nice),
         Double(system &- old.system),
         Double(idle &- old.idle))
    }
}

nonisolated struct CPUSampler {
    private let host = mach_host_self()
    private let clusters = CPUSampler.readClusters()
    private var previous: [CPUTicks] = []

    /// Returns nil on the first call (there is nothing to compare against yet) or if the kernel call fails.
    mutating func sample() -> CPUSnapshot? {
        guard let current = readTicks() else { return nil }
        defer { previous = current }
        guard previous.count == current.count else { return nil }

        var user = 0.0, system = 0.0, all = 0.0
        var cores: [CoreLoad] = []
        for (index, ticks) in current.enumerated() {
            let d = ticks.delta(since: previous[index])
            let sum = d.user + d.system + d.idle
            user += d.user
            system += d.system
            all += sum
            cores.append(CoreLoad(id: index,
                                  cluster: clusters[index] ?? "",
                                  load: sum > 0 ? (d.user + d.system) / sum : 0))
        }
        guard all > 0 else { return nil }

        var average = [0.0]
        getloadavg(&average, 1)
        return CPUSnapshot(load: CPULoad(user: user / all, system: system / all),
                           cores: cores,
                           loadAverage: average[0])
    }

    private func readTicks() -> [CPUTicks]? {
        var coreCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        guard host_processor_info(host, PROCESSOR_CPU_LOAD_INFO, &coreCount, &info, &infoCount) == KERN_SUCCESS,
              let info else { return nil }
        defer {
            vm_deallocate(mach_task_self_,
                          vm_address_t(bitPattern: info),
                          vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride))
        }
        return (0..<Int(coreCount)).map { core in
            let base = core * Int(CPU_STATE_MAX)
            func value(_ state: Int32) -> UInt32 { UInt32(bitPattern: info[base + Int(state)]) }
            return CPUTicks(user: value(CPU_STATE_USER), system: value(CPU_STATE_SYSTEM),
                            idle: value(CPU_STATE_IDLE), nice: value(CPU_STATE_NICE))
        }
    }

    /// Maps logical core number to cluster letter using the device tree (Apple silicon only).
    private static func readClusters() -> [Int: String] {
        let cpus = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/cpus")
        guard cpus != 0 else { return [:] }
        defer { IOObjectRelease(cpus) }

        var iterator: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(cpus, "IODeviceTree", &iterator) == KERN_SUCCESS else { return [:] }
        defer { IOObjectRelease(iterator) }

        var result: [Int: String] = [:]
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            func property(_ key: String) -> Any? {
                IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
            }
            guard let type = property("cluster-type") as? Data,
                  let letter = type.first(where: { $0 != 0 }) else { continue }
            let id: Int? = switch property("logical-cpu-id") {
            case let number as NSNumber: number.intValue
            case let data as Data: data.reversed().reduce(0) { $0 << 8 | Int($1) }
            default: nil
            }
            if let id { result[id] = String(UnicodeScalar(letter)) }
        }
        return result
    }
}
