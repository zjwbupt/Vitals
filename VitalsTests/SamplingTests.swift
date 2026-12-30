import Darwin
import Foundation
import Testing
@testable import Vitals

struct SamplingTests {
    @Test func tickCountersSurviveWrapAround() {
        let old = CPUTicks(user: .max - 4, system: 10, idle: 100, nice: 0)
        let delta = CPUTicks(user: 5, system: 20, idle: 180, nice: 3).delta(since: old)
        #expect(delta.user == 13)
        #expect(delta.system == 10)
        #expect(delta.idle == 80)
    }

    @Test func cpuSampleIsWithinRange() async throws {
        var sampler = CPUSampler()
        let first = sampler.sample()
        #expect(first == nil)
        try await Task.sleep(for: .milliseconds(300))
        let second = sampler.sample()
        let sample = try #require(second)
        #expect((0...1).contains(sample.load.total))
        #expect(sample.cores.count == ProcessInfo.processInfo.processorCount)
    }

    @Test func memoryBreakdownUsesActivityMonitorCategories() {
        var stats = vm_statistics64()
        stats.internal_page_count = 100
        stats.purgeable_count = 10
        stats.wire_count = 30
        stats.compressor_page_count = 20
        stats.external_page_count = 40
        let memory = MemorySampler.breakdown(stats, pageSize: 2, total: 1000)
        #expect(memory.app == 180)
        #expect(memory.used == 280)
        #expect(memory.cached == 100)
    }

    @Test func memorySampleIsPlausible() throws {
        let memory = try #require(MemorySampler().sample())
        #expect(memory.used > 0 && memory.used <= memory.total)
        #expect((0...1).contains(memory.pressure))
    }

    @Test func parsesProcessLinesWithSpacesInPath() throws {
        let line = "  431  39:32.59 1024 /Applications/T3 Code (Beta).app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper"
        let entry = try #require(ProcessEntry(line: line[...]))
        #expect(entry.pid == 431)
        #expect(abs(entry.cpuSeconds - 2372.59) < 0.001)
        #expect(entry.residentBytes == 1_048_576)
        #expect(entry.groupID == "/Applications/T3 Code (Beta).app")
        #expect(ProcessEntry(line: "garbage") == nil)
    }

    @Test func helpersAreFoldedIntoTheirApp() throws {
        let main = try #require(ProcessEntry(line: "1 0:03.00 10 /A.app/Contents/MacOS/A"))
        let helper = try #require(ProcessEntry(line: "2 0:01.00 10 /A.app/Contents/Frameworks/H.app/Contents/MacOS/H"))
        let mainBefore = try #require(ProcessEntry(line: "1 0:01.00 10 /A.app/Contents/MacOS/A"))
        let apps = ProcessSampler.group([main, helper], previous: [1: mainBefore], elapsed: 2, coreCount: 2) { _ in 5 }
        #expect(apps.count == 1)
        #expect(apps[0].memory == 10)
        // (2 s + 1 s) of CPU over a 2 s window on 2 cores.
        #expect(abs(apps[0].cpu - 0.75) < 0.001)
    }

    @MainActor @Test func panelReadingsFreezeWhileClosed() async throws {
        let monitor = SystemMonitor()
        let session = Task { await monitor.runPanel() }
        try await Task.sleep(for: .milliseconds(800))
        #expect(monitor.panel == monitor.current)
        #expect(!monitor.apps.isEmpty)

        session.cancel()
        await session.value
        let frozen = monitor.panel
        try await Task.sleep(for: .seconds(2.5))
        #expect(monitor.panel == frozen)
        #expect(monitor.current != frozen)
    }

    @Test func networkRateSurvivesWrapAndReset() throws {
        let wrap: UInt64 = 1 << 32
        let old = ["en0": InterfaceCounters(received: wrap - 1000, sent: 500),
                   "en1": InterfaceCounters(received: 900_000, sent: 900_000)]
        let new = ["en0": InterfaceCounters(received: 3000, sent: 2500),   // received wrapped
                   "en1": InterfaceCounters(received: 0, sent: 0),         // interface was reset
                   "en5": InterfaceCounters(received: 7_000, sent: 7_000)] // just plugged in
        let rate = try #require(NetworkSampler.rate(from: old, to: new, elapsed: 2))
        #expect(rate == NetworkRate(down: 2000, up: 1000))
    }

    @MainActor @Test(arguments: [(0, "0 KB/s"), (842_400, "842 KB/s"), (999_600, "1.0 MB/s"),
                                 (12_440_000, "12.4 MB/s"), (99_960_000, "100 MB/s"), (1_260_000_000, "1.3 GB/s")])
    func networkRateText(bytes: Double, expected: String) {
        #expect(NetworkRate.text(bytes) == expected)
    }
}
