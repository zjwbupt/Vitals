import Darwin
import Foundation

/// One row in the "top apps" list. Helper processes are folded into the app that contains them.
nonisolated struct AppUsage: Identifiable, Equatable, Sendable {
    /// Path of the outermost .app bundle, or of the executable for anything else.
    let id: String
    /// Share of the whole machine, 0...1, so rows add up to the headline CPU number.
    var cpu: Double
    var memory: UInt64

    var isApp: Bool { id.hasSuffix(".app") }
}

nonisolated struct ProcessEntry: Equatable, Sendable {
    let pid: pid_t
    let cpuSeconds: Double
    let residentBytes: UInt64
    let path: String

    /// Parses a line of `ps -o pid=,time=,rss=,comm=`.
    init?(line: Substring) {
        let fields = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
        guard fields.count == 4,
              let pid = pid_t(fields[0]),
              let seconds = Self.seconds(fields[1]),
              let kilobytes = UInt64(fields[2]) else { return nil }
        self.pid = pid
        cpuSeconds = seconds
        residentBytes = kilobytes * 1024
        path = fields[3].trimmingCharacters(in: .whitespaces)
    }

    /// "39:32.59" or "1:02:03.40" to seconds.
    static func seconds(_ text: Substring) -> Double? {
        var result = 0.0
        for part in text.split(separator: ":") {
            guard let value = Double(part) else { return nil }
            result = result * 60 + value
        }
        return result
    }

    var groupID: String {
        guard let range = path.range(of: ".app/") else { return path }
        return String(path[..<range.lowerBound]) + ".app"
    }
}

/// Samples every process through `/bin/ps`, which is setuid root and therefore sees
/// system processes that libproc hides from a normal user. A run costs about 20 ms.
actor ProcessSampler {
    private var previous: [pid_t: ProcessEntry] = [:]
    private var previousTime: ContinuousClock.Instant?
    private let coreCount = Double(ProcessInfo.processInfo.activeProcessorCount)

    /// Forgets the last sample, so the next one starts a fresh measuring window.
    func reset() {
        previous = [:]
        previousTime = nil
    }

    /// CPU shares are nil until there are two samples to compare.
    func sample() throws -> (apps: [AppUsage], hasCPU: Bool) {
        let entries = try Self.readProcesses()
        let now = ContinuousClock.now
        let elapsed = previousTime.map { (now - $0) / .seconds(1) }
        defer {
            previous = Dictionary(entries.map { ($0.pid, $0) }, uniquingKeysWith: { $1 })
            previousTime = now
        }
        let apps = Self.group(entries, previous: previous, elapsed: elapsed, coreCount: coreCount) {
            Self.footprint(of: $0.pid) ?? $0.residentBytes
        }
        return (apps, elapsed != nil)
    }

    static func group(_ entries: [ProcessEntry], previous: [pid_t: ProcessEntry], elapsed: Double?,
                      coreCount: Double, memory: (ProcessEntry) -> UInt64) -> [AppUsage] {
        var groups: [String: AppUsage] = [:]
        for entry in entries {
            var cpu = 0.0
            if let elapsed, elapsed > 0 {
                // A process born inside the window has used all of its time inside it.
                let old = previous[entry.pid].flatMap { $0.path == entry.path ? $0.cpuSeconds : nil } ?? 0
                cpu = min(max(entry.cpuSeconds - old, 0) / elapsed / coreCount, 1)
            }
            groups[entry.groupID, default: AppUsage(id: entry.groupID, cpu: 0, memory: 0)].cpu += cpu
            groups[entry.groupID]?.memory += memory(entry)
        }
        return Array(groups.values)
    }

    private static func readProcesses() throws -> [ProcessEntry] {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(filePath: "/bin/ps")
        process.arguments = ["-Axo", "pid=,time=,rss=,comm="]
        process.environment = ["LC_ALL": "C"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = try output.fileHandleForReading.readToEnd() ?? Data()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
            .split(separator: "\n")
            .compactMap(ProcessEntry.init(line:))
            .filter { $0.pid != process.processIdentifier }
    }

    /// The figure Activity Monitor shows. Only readable for the user's own processes.
    private static func footprint(of pid: pid_t) -> UInt64? {
        var info = rusage_info_v4()
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        return status == 0 ? info.ri_phys_footprint : nil
    }
}
