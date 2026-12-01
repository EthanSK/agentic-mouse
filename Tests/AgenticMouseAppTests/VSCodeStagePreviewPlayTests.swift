// Exercise held Play ownership and lease cancellation without any real input or navigation. — GPT-6.1 Sol
import Foundation
import ScimitarKit
import XCTest
@testable import AgenticMouseApp

@MainActor
final class VSCodeStagePreviewPlayTests: XCTestCase {
    private let id = "00000000-0000-4000-8000-000000000001"

    func testUnobservedFutureWheelCannotSupplyADirectionLater() {
        var time: TimeInterval = 10
        let controller = VSCodeStagePreviewPlayController(scheduler: ManualTickScheduler(), allowed: { _ in true },
            send: { _, done in done(true) }, uptime: { time },
            wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
        controller.recordPreviewWheel(source: .razer, direction: .next, inputTime: 11)
        time = 12
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: time))
        XCTAssertNil(controller.lastDirection(for: .razer))
    }

    func testScrollArrivingBetweenPhysicalClickAndAdmissionUsesLatestHeldDirection() {
        for source in [MouseSource.corsair, .razer] {
            var time: TimeInterval = 10
            var packets: [VSCodeStagePreviewPlayController.Packet] = []
            let controller = VSCodeStagePreviewPlayController(scheduler: ManualTickScheduler(), allowed: { _ in true },
                send: { packets.append($0); $1(true) }, uptime: { time },
                wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
            controller.recordPreviewWheel(source: source, direction: .next, inputTime: time)
            let clickTime = time
            time += 0.05
            controller.recordPreviewWheel(source: source, direction: .previous, inputTime: time)
            XCTAssertTrue(controller.pressWheel(source: source, inputTime: clickTime))
            XCTAssertEqual(packets.first?.action, .previous)
            XCTAssertEqual(packets.first?.atMs, 10_000, "The click retains its own delivery deadline")
        }
    }

    func testEveryV2ClickCanRestartAnExpiredReceiverOrUpdateDirectionWithoutToggling() {
        for source in [MouseSource.corsair, .razer] {
            let scheduler = ManualTickScheduler()
            var time: TimeInterval = 10
            var packets: [VSCodeStagePreviewPlayController.Packet] = []
            var completions: [(Bool) -> Void] = []
            var nextID = 0
            let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in true },
                supportsFreshClicks: { true }, send: { packets.append($0); completions.append($1) },
                uptime: { time }, wallMilliseconds: { Int64(time * 1000) },
                makeID: { nextID += 1; return String(format: "00000000-0000-4000-8000-%012d", nextID) })
            controller.recordPreviewWheel(source: source, direction: .next, inputTime: time)
            XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
            time += 0.25; scheduler.fire()
            time += 8 // The destination may have expired while the sender still has a session.
            controller.recordPreviewWheel(source: source, direction: .previous, inputTime: time)
            XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
            XCTAssertEqual(packets.map(\.action), [.next, .renew, .previous])
            XCTAssertNotEqual(packets.first?.id, packets.last?.id)
            let currentID = packets.last?.id
            completions[0](false)
            completions[1](false)
            XCTAssertTrue(scheduler.isRunning, "Old delivery failures cannot cancel the newer real click")
            time += 0.25; scheduler.fire()
            XCTAssertEqual(packets.last?.action, .renew)
            XCTAssertEqual(packets.last?.id, currentID)
            controller.cancel(source: source)
            XCTAssertEqual(packets.last?.action, .stop)
            XCTAssertEqual(packets.last?.id, currentID)
            XCTAssertNil(controller.lastDirection(for: source))
        }
    }

    func testFreshV2ClickUsesLatestDirectionWhileTheEarlierStartIsInFlight() {
        var time: TimeInterval = 10
        var nextID = 0
        var packets: [VSCodeStagePreviewPlayController.Packet] = []
        let controller = VSCodeStagePreviewPlayController(scheduler: ManualTickScheduler(), allowed: { _ in true },
            supportsFreshClicks: { true }, send: { packet, _ in packets.append(packet) }, uptime: { time },
            wallMilliseconds: { Int64(time * 1000) },
            makeID: { nextID += 1; return String(format: "00000000-0000-4000-8000-%012d", nextID) })
        controller.recordPreviewWheel(source: .razer, direction: .next, inputTime: time)
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: time))
        time += 0.1
        controller.recordPreviewWheel(source: .razer, direction: .previous, inputTime: time)
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: time))
        XCTAssertEqual(packets.map(\.action), [.next, .previous])
        XCTAssertEqual(packets.last?.atMs, 10_100)
    }

    func testFreshClickAfterEightSecondsStillUsesTheSameHeldDirection() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                var time: TimeInterval = 10
                var packets: [VSCodeStagePreviewPlayController.Packet] = []
                let controller = VSCodeStagePreviewPlayController(scheduler: ManualTickScheduler(), allowed: { _ in true },
                    send: { packets.append($0); $1(true) }, uptime: { time },
                    wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
                controller.recordPreviewWheel(source: source, direction: direction, inputTime: time)
                time += 8
                XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
                XCTAssertEqual(packets.first?.action, direction == .next ? .next : .previous)
                XCTAssertEqual(packets.first?.atMs, 18_000, "Only the fresh click timestamps the Play packet")
            }
        }
    }

    func testProofRefreshDoesNotDiscardTheHeldWheelDirection() {
        for source in [MouseSource.corsair, .razer] {
            for firstWheelDuringRefresh in [true, false] {
                var ready = true
                var time: TimeInterval = 10
                var packets: [VSCodeStagePreviewPlayController.Packet] = []
                let controller = VSCodeStagePreviewPlayController(scheduler: ManualTickScheduler(), allowed: { _ in true }, canSend: { ready },
                    send: { packets.append($0); $1(true) }, uptime: { time },
                    wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
                if !firstWheelDuringRefresh { controller.recordPreviewWheel(source: source, direction: .next, inputTime: time) }
                ready = false; time += 1
                controller.recordPreviewWheel(source: source, direction: .previous, inputTime: time)
                ready = true; time += 8
                XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
                XCTAssertEqual(packets.first?.action, .previous)
            }
        }
    }

    func testBlockedClickPreservesDirectionButOwnershipLossClearsIt() {
        let scheduler = ManualTickScheduler()
        var held = true, ready = true
        var time: TimeInterval = 10
        var packets: [VSCodeStagePreviewPlayController.Packet] = []
        let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in held }, canSend: { ready },
            send: { packets.append($0); $1(true) }, uptime: { time },
            wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
        controller.recordPreviewWheel(source: .razer, direction: .next, inputTime: time)
        ready = false; time += 8
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: time))
        XCTAssertTrue(packets.isEmpty)
        XCTAssertFalse(scheduler.isRunning)
        ready = true; time += 8
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: time))
        ready = false; time += 0.25; scheduler.fire()
        XCTAssertEqual(packets.map(\.action), [.next, .stop], "Renewal still needs current host proof")
        XCTAssertFalse(scheduler.isRunning)
        ready = true; time += 8; scheduler.fire()
        XCTAssertEqual(packets.map(\.action), [.next, .stop], "Recovering proof cannot resume Play by itself")
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: time), "A fresh click retains the direction of the same physical hold")
        XCTAssertEqual(packets.map(\.action), [.next, .stop, .next])
        controller.recordPreviewWheel(source: .razer, direction: .previous, inputTime: time)
        held = false; time += 8
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: time))
        held = true
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: time), "A lost owner cannot regain its old direction")
        controller.recordPreviewWheel(source: .razer, direction: .previous, inputTime: time)
        controller.cancel(source: .razer)
        time += 8
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: time), "Release also clears the direction")
    }

    func testWheelDirectionThenClickStartsOnceAndReleaseStopsTheSameLease() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                let scheduler = ManualTickScheduler()
                var time: TimeInterval = 10
                var packets: [VSCodeStagePreviewPlayController.Packet] = []
                let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { $0 == source },
                    send: { packets.append($0); $1(true) }, uptime: { time },
                    wallMilliseconds: { 1_000_000 + Int64(time * 1000) }, makeID: { self.id })
                XCTAssertFalse(controller.pressWheel(source: source, inputTime: time), "A hold alone does not choose a direction")
                controller.recordPreviewWheel(source: source, direction: direction, inputTime: time)
                XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
                XCTAssertTrue(controller.pressWheel(source: source, inputTime: time))
                XCTAssertEqual(packets.count, 1, "Repeated wheel clicks must not toggle or restart")
                XCTAssertEqual(packets.first?.action, direction == .next ? .next : .previous)
                XCTAssertEqual(scheduler.interval, 0.25)
                time += 0.25; scheduler.fire()
                XCTAssertEqual(packets.last?.action, .renew)
                controller.cancel(source: source)
                XCTAssertEqual(packets.last?.action, .stop)
                XCTAssertEqual(Set(packets.map(\.id)), [id])
                XCTAssertEqual(packets.map(\.source), Array(repeating: source, count: 3))
                XCTAssertFalse(scheduler.isRunning)
                XCTAssertFalse(controller.pressWheel(source: source, inputTime: time), "A new hold needs fresh wheel input")
            }
        }
    }

    func testFailedBeginAndRenewStopButTheSameHoldCanRetryItsDirection() {
        for rejectBegin in [true, false] {
            let scheduler = ManualTickScheduler()
            var time: TimeInterval = 10
            var actions: [VSCodeStagePreviewPlayController.Action] = []
            let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in true },
                send: { packet, done in actions.append(packet.action); done(packet.action == .stop || (!rejectBegin && packet.action != .renew)) },
                uptime: { time }, wallMilliseconds: { Int64(time*1000) }, makeID: { self.id })
            controller.recordPreviewWheel(source: .razer, direction: .previous, inputTime: time)
            XCTAssertEqual(controller.pressWheel(source: .razer, inputTime: time), !rejectBegin)
            if !rejectBegin { time += 0.25; scheduler.fire() }
            XCTAssertEqual(actions, rejectBegin ? [.previous,.stop] : [.previous,.renew,.stop])
            XCTAssertFalse(scheduler.isRunning)
            XCTAssertEqual(controller.lastDirection(for: .razer), .previous)
            time += 1
            XCTAssertEqual(controller.pressWheel(source: .razer, inputTime: time), !rejectBegin)
        }
    }

    func testOtherSourceCannotStartOrCancelTheOwnersPlay() {
        let scheduler = ManualTickScheduler()
        var packets: [VSCodeStagePreviewPlayController.Packet] = []
        let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in true },
            send: { packets.append($0); $1(true) }, uptime: { 10 }, wallMilliseconds: { 1_000_000 }, makeID: { self.id })
        controller.recordPreviewWheel(source: .razer, direction: .previous, inputTime: 10)
        XCTAssertFalse(controller.pressWheel(source: .corsair, inputTime: 10))
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: 10))
        controller.cancel(source: .corsair)
        XCTAssertEqual(packets.count, 1)
        XCTAssertTrue(scheduler.isRunning)
        controller.cancelAll()
        XCTAssertEqual(packets.last?.source, .razer)
        XCTAssertEqual(packets.last?.action, .stop)
    }

    func testLostContextOrExpiredLeaseStopsRatherThanRevivingOnTheNextTick() {
        for expired in [true, false] {
            let scheduler = ManualTickScheduler()
            var allowed = true
            var time: TimeInterval = 10
            var packets: [VSCodeStagePreviewPlayController.Packet] = []
            let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in allowed },
                send: { packets.append($0); $1(true) }, uptime: { time }, wallMilliseconds: { Int64(time * 1000) }, makeID: { self.id })
            controller.recordPreviewWheel(source: .razer, direction: .next, inputTime: time)
            XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: time))
            if expired { time += 0.75 } else { allowed = false; time += 0.25 }
            scheduler.fire()
            XCTAssertEqual(packets.map(\.action), [.next, .stop])
            XCTAssertFalse(scheduler.isRunning)
        }
    }

    func testRejectedOrDelayedStartCannotLeaveARenewalTimer() {
        let scheduler = ManualTickScheduler()
        var complete: ((Bool) -> Void)?
        var packets: [VSCodeStagePreviewPlayController.Packet] = []
        let controller = VSCodeStagePreviewPlayController(scheduler: scheduler, allowed: { _ in true },
            send: { packets.append($0); if $0.action != .stop { complete = $1 } },
            uptime: { 10 }, wallMilliseconds: { 1_000_000 }, makeID: { self.id })
        controller.recordPreviewWheel(source: .razer, direction: .next, inputTime: 9)
        XCTAssertFalse(controller.pressWheel(source: .razer, inputTime: 9), "Input delayed past the lease is stale")
        XCTAssertTrue(controller.pressWheel(source: .razer, inputTime: 10))
        controller.cancel(source: .razer)
        complete?(true)
        XCTAssertFalse(scheduler.isRunning, "Late bridge success cannot reopen a released hold")
        XCTAssertEqual(packets.map(\.action), [.next, .stop])
    }

    func testWireAllowsOnlyExactSourcesPathsAndUUIDv4() throws {
        for source in [MouseSource.corsair, .razer] {
            for action in [VSCodeStagePreviewPlayController.Action.next, .previous, .renew, .stop] {
                let packet = VSCodeStagePreviewPlayController.Packet(action: action, source: source, id: id, atMs: 1_000_000)
                XCTAssertEqual(VSCodeCommandBridge.stagePreviewPlayURL(packet)?.absoluteString,
                    "vscode://ethansk.better-git-vscode/mouse-stage-preview-play/\(action.rawValue)?source=\(source.rawValue)&id=\(id)&atMs=1000000")
            }
            let data = Data("{\"command\":\"agentic_mouse_vscode_stage_preview_play\",\"source\":\"\(source.rawValue)\"}".utf8)
            XCTAssertEqual(try VSCodeStagePreviewPlayCommand.decode(data).source, source)
        }
        for source in ["wand", "unknown"] {
            XCTAssertThrowsError(try VSCodeStagePreviewPlayCommand.decode(Data("{\"command\":\"agentic_mouse_vscode_stage_preview_play\",\"source\":\"\(source)\"}".utf8)))
        }
        for token in ["not-a-uuid", "00000000-0000-1000-8000-000000000001", id.uppercased()+"?extra=1"] {
            XCTAssertNil(VSCodeCommandBridge.stagePreviewPlayURL(.init(action: .next, source: .razer, id: token, atMs: 10)))
        }
        XCTAssertNil(VSCodeCommandBridge.stagePreviewPlayURL(.init(action: .next, source: .wand, id: id, atMs: 10)))
    }
}
