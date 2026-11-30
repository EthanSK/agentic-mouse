@testable import AgenticMouseApp
import ScimitarKit
import XCTest

/// Exercises owner destruction without creating a system event tap. — GPT-6.1 Sol
final class ScrollWheelChordMonitorLifecycleTests: XCTestCase {
    func testOwnerCanStopAndReleaseMonitorWhileClearReadsItsCurrentControl() {
        let owner = MonitorOwner()
        weak var releasedMonitor = owner.monitor

        owner.stopAndRelease()

        XCTAssertNil(releasedMonitor)
        XCTAssertEqual(owner.clearedSources, MouseSource.allCases)
        XCTAssertEqual(owner.controlsSeenDuringClear[.corsair], .codexResponseSpeed)
        XCTAssertEqual(owner.controlsSeenDuringClear[.razer], .youtubeScrub)
    }

    func testFinalDestructionDoesNotReplayClearCallbacks() {
        var monitor: ScrollWheelChordMonitor? = makeMonitor()
        weak var releasedMonitor = monitor
        monitor?.setActive(.youtubeScrub, for: .corsair)
        var clearedSources: [MouseSource] = []
        monitor?.onClear = { source, _ in clearedSources.append(source) }

        monitor = nil

        XCTAssertNil(releasedMonitor)
        XCTAssertTrue(clearedSources.isEmpty)
    }

    func testExplicitStopKeepsClearOrderingAndResetsEverySourceAndVolumeModifier() {
        let monitor = makeMonitor()
        monitor.setActive(.codexResponseSpeed, for: .corsair)
        monitor.setActive(.youtubeScrub, for: .razer)
        monitor.handle(YouTubeVolumeModifierCommand(source: .razer, phase: .press))
        var clearedSources: [MouseSource] = []
        var controlsSeenDuringClear: [MouseSource: WheelChordControl] = [:]
        var volumeSeenDuringClear = false
        monitor.onClear = { [weak monitor] source, nextControl in
            XCTAssertNil(nextControl)
            clearedSources.append(source)
            controlsSeenDuringClear[source] = monitor?.activeControl(for: source)
            if source == .razer {
                volumeSeenDuringClear = monitor?.isYouTubeVolumeModifierActive(for: source) == true
            }
        }

        monitor.stop()

        XCTAssertEqual(clearedSources, MouseSource.allCases)
        XCTAssertEqual(controlsSeenDuringClear[.corsair], .codexResponseSpeed)
        XCTAssertEqual(controlsSeenDuringClear[.razer], .youtubeScrub)
        XCTAssertTrue(volumeSeenDuringClear)
        for source in MouseSource.allCases {
            XCTAssertNil(monitor.activeControl(for: source))
            XCTAssertFalse(monitor.isYouTubeVolumeModifierActive(for: source))
        }
        XCTAssertFalse(monitor.isRunning)

        monitor.stop()
        XCTAssertEqual(clearedSources, MouseSource.allCases + MouseSource.allCases)
    }

    private func makeMonitor() -> ScrollWheelChordMonitor {
        ScrollWheelChordMonitor(
            inputAllowed: { true },
            log: Log(category: "wheel-cleanup-lifecycle-test", sink: RecordingLogSink())
        )
    }

    /// Recreates the optional-owner read from AppDelegate's clear callback. — GPT-6.1 Sol
    private final class MonitorOwner {
        var monitor: ScrollWheelChordMonitor?
        var clearedSources: [MouseSource] = []
        var controlsSeenDuringClear: [MouseSource: WheelChordControl] = [:]

        init() {
            monitor = ScrollWheelChordMonitor(
                inputAllowed: { true },
                log: Log(category: "wheel-cleanup-owner-test", sink: RecordingLogSink())
            )
            monitor?.setActive(.codexResponseSpeed, for: .corsair)
            monitor?.setActive(.youtubeScrub, for: .razer)
            monitor?.onClear = { [weak self] source, _ in
                guard let self else { return }
                self.clearedSources.append(source)
                self.controlsSeenDuringClear[source] = self.activeWheelControl(for: source)
            }
        }

        @inline(never) func stopAndRelease() {
            monitor?.stop()
            monitor = nil
        }

        @inline(never) private func activeWheelControl(for source: MouseSource) -> WheelChordControl? {
            monitor?.activeControl(for: source)
        }
    }
}
