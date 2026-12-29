import XCTest
@testable import AgenticMouseApp

final class WandContextSenderTests: XCTestCase {
    func testRapidMotionDoesNotEchoAnUnchangedLeaseForEverySample() {
        var heartbeat = WandContextSender.Heartbeat()
        let status = WandContextSender.Status(active: true, movableWindows: [100, 101])
        var sent: [TimeInterval] = []
        for sample in 0...416 {
            let instant = Double(sample) / 416
            heartbeat.publish(status, now: instant) { value in
                XCTAssertEqual(value, status)
                sent.append(instant)
                return true
            }
        }
        XCTAssertEqual(sent.first, 0)
        XCTAssertTrue((4...6).contains(sent.count))
        for (start, end) in zip(sent, sent.dropFirst()) {
            XCTAssertLessThanOrEqual(end - start, 0.25)
        }
        heartbeat.publish(status, now: 1.25) { _ in sent.append(1.25); return true }
        XCTAssertEqual(sent.last, 1.25, "The normal watchdog must keep the HUD alive at rest")
    }

    func testEveryStateChangeAndCloseAreImmediateEvenAfterAFailedWrite() {
        var heartbeat = WandContextSender.Heartbeat()
        var frame = WandContextSender.Status(active: true)
        var count = 0
        func publish(_ status: WandContextSender.Status, succeeds: Bool = true) {
            let before = count
            heartbeat.publish(status, now: 1) { value in
                XCTAssertEqual(value, status)
                count += 1
                return succeeds
            }
            XCTAssertEqual(count, before + 1)
        }
        publish(frame)
        frame.movableWindows = [9]
        publish(frame)
        frame.releasedAdjustment = UUID().uuidString
        publish(frame)
        frame.appMode = "codex"
        publish(frame)
        frame.reviewMode = "changes"
        publish(frame)
        frame.reviewSelection = "files"
        publish(frame)
        frame.screenshotActive = true
        publish(frame)
        frame.switchAppAdjusting = true
        publish(frame, succeeds: false)
        publish(frame)
        publish(.init(active: false))
        publish(.init(active: false))
        publish(frame)
    }
}
