@testable import AgenticMouseApp
import ScimitarKit
import XCTest

/// No real Chrome session, media, DNC post or clock waits.
@MainActor
final class YouTubePlaybackRequestsTests: XCTestCase {
    func testYouTubeCardAndMouseClicksKeepTheSameWireFormatAndStayRepeatable() {
        for source in [MouseSource.wand, .corsair, .razer] {
            let f = Fixture()
            let clicks = YouTubeClickController(playback: f.requests)
            XCTAssertTrue(clicks.togglePlayback(source: source))
            XCTAssertEqual(f.posts.count, 1)
            XCTAssertEqual(f.posts[0].0, YouTubeClickController.notification)
            XCTAssertEqual(Set(f.posts[0].1.keys), ["videoAction", "requestId", "issuedAt"])
            XCTAssertEqual(f.posts[0].1["videoAction"] as? String, "togglePlayback")
            XCTAssertTrue(f.notices.isEmpty, "A legacy Bridge need not reply")
            let reply = f.refusal("togglePlayback")
            f.requests.receive(reply)
            f.requests.receive(reply)
            XCTAssertEqual(f.notices, [source])
            XCTAssertTrue(clicks.togglePlayback(source: source))
            XCTAssertEqual(f.posts.count, 2, "Only actual taps issue requests")
            XCTAssertNotEqual(f.posts[0].1["requestId"] as? String, f.posts[1].1["requestId"] as? String)
        }
    }

    func testRejectedScrubIsOneNoticeAndNeverBecomesAPlayCommand() throws {
        let f = Fixture()
        let seek = ModeUtilityActionExecutor(playback: f.requests)
        for (step, action, name) in [
            (YouTubeSeekAction.forwardFiveSeconds, "seekForward", ModeUtilityActionExecutor.youtubeSeekForwardFiveSecondsNotification),
            (.backwardFiveSeconds, "seekBackward", ModeUtilityActionExecutor.youtubeSeekBackwardFiveSecondsNotification)
        ] {
            try seek.performYouTubeSeek(step, source: .wand).get()
            XCTAssertEqual(f.posts.last?.0, name)
            XCTAssertEqual(Set(f.posts.last!.1.keys), ["requestId", "issuedAt"])
            f.requests.receive(f.refusal(action))
        }
        XCTAssertEqual(f.notices, [.wand])
        XCTAssertEqual(f.posts.count, 2)
        f.clock.advance(by: 5)
        try seek.perform(.rewindYouTubeFiveSeconds, source: .razer).get()
        f.requests.receive(f.refusal("seekBackward"))
        XCTAssertEqual(f.notices, [.wand, .razer])
    }

    func testOnlyTheExistingBeginTokenCanExplainARefusedSpeedRequest() {
        let f = Fixture()
        let clock = ManualTickScheduler()
        let token = UUID().uuidString
        let speed = ChromeYouTubeSpeedHoldController(
            scheduler: clock, playback: f.requests, makeToken: { token })
        XCTAssertTrue(speed.beginMomentaryHold(source: .wand))
        XCTAssertTrue(speed.beginMomentaryHold(source: .corsair))
        XCTAssertEqual(f.posts.count, 1)
        XCTAssertEqual(f.posts[0].0, ChromeYouTubeSpeedHoldController.beginNotification)
        XCTAssertEqual(Set(f.posts[0].1.keys), ["holdToken", "issuedAt"])
        XCTAssertEqual(f.posts[0].1["holdToken"] as? String, token)
        f.requests.receive(f.refusal("speedBegin", replacing: ["requestId": UUID().uuidString]))
        XCTAssertTrue(f.notices.isEmpty)
        f.requests.receive(f.refusal("speedBegin"))
        XCTAssertEqual(f.notices, [.wand])
        XCTAssertTrue(clock.isRunning, "An external notice cannot modify a hold")
        XCTAssertEqual(f.posts.count, 1)
        clock.stop()
    }

    func testNoStaleDuplicateOrUnmatchedExplanation() {
        let f = Fixture()
        let action = "togglePlayback"
        let clicks = YouTubeClickController(playback: f.requests)
        XCTAssertTrue(clicks.togglePlayback(source: .wand))
        let old = f.refusal(action)
        XCTAssertTrue(clicks.togglePlayback(source: .wand))
        f.requests.receive(old)
        for invalid: [String: Any] in [
            ["protocolVersion": true], ["protocolVersion": 1.0], ["issuedAt": 1],
            ["requestId": UUID().uuidString], ["reason": "noPlayer"], ["message": "unexpected"],
            ["action": "seekForward"]
        ] {
            f.requests.receive(f.refusal(action, replacing: invalid))
        }
        let fresh = f.refusal(action)
        f.requests.receive(.init(name: fresh.name, object: "unexpected", userInfo: fresh.userInfo))
        f.requests.receive(.init(name: .init("wrong"), object: nil, userInfo: fresh.userInfo))
        XCTAssertTrue(f.notices.isEmpty)
        f.clock.advance(by: 2)
        f.requests.receive(fresh)
        XCTAssertTrue(clicks.togglePlayback(source: .wand))
        let beforeSleep = f.refusal(action)
        f.requests.cancelAll()
        f.requests.receive(beforeSleep)
        XCTAssertTrue(f.notices.isEmpty)
        XCTAssertTrue(clicks.togglePlayback(source: .wand))
        f.requests.receive(f.refusal(action))
        XCTAssertEqual(f.notices, [.wand])
        XCTAssertEqual(f.posts.count, 4)
    }

    func testIndependentSourcesAndBlockedInput() {
        let f = Fixture()
        let clicks = YouTubeClickController(inputAllowed: { $0 != .razer }, playback: f.requests)
        XCTAssertTrue(clicks.togglePlayback(source: .wand))
        let wand = f.refusal("togglePlayback")
        XCTAssertTrue(clicks.togglePlayback(source: .corsair))
        XCTAssertFalse(clicks.togglePlayback(source: .razer))
        f.requests.receive(wand)
        XCTAssertEqual(f.notices, [.wand])
        XCTAssertEqual(f.posts.count, 2)
    }

    @MainActor
    private final class Fixture {
        let clock = ManualClock(now: 10)
        var posts: [(Notification.Name, [String: Any])] = []
        var notices: [MouseSource] = []
        lazy var requests: YouTubePlaybackRequests = {
            let requests = YouTubePlaybackRequests(clock: clock, post: { [weak self] name, info in
                self?.posts.append((name, info))
            })
            requests.onDisconnected = { [weak self] in self?.notices.append($0) }
            return requests
        }()

        func refusal(_ action: String, replacing invalid: [String: Any] = [:]) -> Notification {
            let info = posts.last!.1
            var fields: [String: Any] = ["protocolVersion": 1, "action": action, "reason": "bridgeDisconnected"]
            fields["requestId"] = info["requestId"] ?? info["holdToken"]
            fields["issuedAt"] = info["issuedAt"]
            fields.merge(invalid) { _, new in new }
            return .init(name: .init("com.ethansk.agenticmouse.youtube.rejected"), object: nil, userInfo: fields)
        }
    }
}
