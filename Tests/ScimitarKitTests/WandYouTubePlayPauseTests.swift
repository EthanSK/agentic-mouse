import XCTest
@testable import ScimitarKit

/// On Home the outer slider adjusts YouTube volume. The inner card and
/// Chrome's separate Play/Pause still share the same command.
final class WandYouTubePlayPauseTests: XCTestCase {
    private let speed = ChromeModeAction.holdYouTubeDoubleSpeed.cell

    private func coordinator(_ app: AppSpecificTarget = .chrome, open: [Int] = []) -> ModePickerCoordinator {
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: RecordingModeHUDPresenter(),
                                                scheduler: ManualTickScheduler(), log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: app, displayName: app.displayName, bundleIdentifier: app.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            for phase in [ModePickerCommand.Phase.press, .release] {
                coordinator.handle(.init(action: .select, source: .wand, physicalCell: PhysicalCell(rawValue: raw)!, phase: phase))
            }
        }
        return coordinator
    }

    // MARK: Where it is

    func testHomeAddsVolumeBeyondTwoTimesAndMovesNothingElse() throws {
        for app in [AppSpecificTarget.chrome, .vsCode, .codex] {
            let layout = coordinator(app).wandRadialLayout
            XCTAssertEqual(layout.ring, WandRingOrder.home, "every ring card keeps its place")
            let youtube = try XCTUnwrap(layout.ringIndex(of: .youtubeScrubWheelControl))
            let twoTimes = try XCTUnwrap(layout.outerIndex(of: .wandSpeed))
            let playback = try XCTUnwrap(layout.outerIndex(of: .wandYouTubePlayPause))
            XCTAssertEqual(layout.outer[playback].layer, 3)
            let volume = try XCTUnwrap(layout.outerIndex(of: .wandYouTubeVolume))
            XCTAssertEqual(layout.outer[twoTimes].layer, 1)
            XCTAssertEqual(layout.outer[volume].layer, 2, "the fourth level, counting the centre")
            XCTAssertEqual(layout.outer[volume].parent, .youtubeScrubWheelControl)
            for index in [twoTimes, volume, playback] {
                XCTAssertEqual(layout.outerAngle(at: index), layout.angle(at: youtube), accuracy: 1e-12, "straight out")
                XCTAssertEqual(layout.outerHalfWidth(at: index) * 2, layout.sectorWidth, accuracy: 1e-12)
            }
        }
    }

    func testOnlyASidewaysParentGetsTheWholeSectorOnTheThirdBand() throws {
        let utility = coordinator(open: [12]).wandRadialLayout
        let copy = try XCTUnwrap(utility.outerIndex(of: .wandCopy))
        XCTAssertEqual(utility.outerHalfWidth(at: copy) * 2, utility.sectorWidth * WandRadialLayout.thirdLayerSpan, accuracy: 1e-12,
                       "Utility's Copy keeps its place and width")
        let home = coordinator().wandRadialLayout
        let sideways = home.ring.indices.filter { home.facesSideways(ring: $0) }.map { home.ring[$0] }
        XCTAssertEqual(sideways, [.youtubeScrubWheelControl, .wandHandwriting], "3 and 9 o'clock")
    }

    func testChromePutsItDirectlyBeyondItsOwnTwoTimes() throws {
        let layout = coordinator(open: [2]).wandRadialLayout
        XCTAssertEqual(layout.outer, [WandOuterCard(cell: .wandYouTubePlayPause, parent: speed, height: .thin, layer: 1)],
                       "no empty level in between")
        XCTAssertTrue(layout.ring.contains(speed))
        XCTAssertFalse(layout.ring.contains(.wandYouTubePlayPause))
    }

    func testOtherPagesAndTheMiceNeverHaveIt() {
        for app in [AppSpecificTarget.codex, .vsCode] {
            XCTAssertFalse(coordinator(app, open: [2]).wandRadialLayout.contains(.wandYouTubePlayPause), "\(app)")
        }
        for page in [9, 12] {
            XCTAssertFalse(coordinator(open: [page]).wandRadialLayout.contains(.wandYouTubePlayPause))
        }
        XCTAssertTrue(WandOuterLayer.cards(page: .chromeWebsites, isHome: false, appTarget: .chrome).isEmpty)
        for source in MouseSource.allCases where source != .wand {
            let hud = RecordingModeHUDPresenter()
            let mouse = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                              log: Log(category: "test", sink: NullLogSink()))
            mouse.resolveFrontmostApp = coordinator().resolveFrontmostApp
            mouse.enterAppSpecific(source: source)
            XCTAssertEqual(hud.snapshots.last?.legend, AppSpecificTarget.chrome.definition.legend, "\(source) keeps its own Chrome page")
        }
    }

    // MARK: Reaching it

    func testReachingOutPassesYouTubeThenTwoTimesThenVolumeThenPlaybackAndBack() {
        let layout = coordinator().wandRadialLayout
        let theta = layout.angle(at: layout.ringIndex(of: .youtubeScrubWheelControl)!)
        var navigator = WandRadialNavigator(layout: layout, start: .switchApp)!
        func travel(_ degrees: Double) -> [PhysicalCell] {
            var visited = [navigator.focusedCell]
            for _ in 0..<Int(abs(degrees) / 0.1) {
                let step = degrees < 0 ? -0.1 : 0.1
                navigator.apply(deltaX: sin(theta) * step, deltaY: -cos(theta) * step)
                if visited.last != navigator.focusedCell { visited.append(navigator.focusedCell) }
            }
            return visited
        }
        let out: [PhysicalCell] = [.switchApp, .youtubeScrubWheelControl, .wandSpeed, .wandYouTubeVolume, .wandYouTubePlayPause]
        XCTAssertEqual(travel(32), out, "one level at a time")
        XCTAssertEqual(travel(-30), Array(out.reversed()), "a long sweep never winds up, and the way back is the same")
    }

    // MARK: Using it

    func testChromePlayPauseActsOnceOnReleaseAndNeverTouchesTheMusicButton() {
        let target = coordinator(open: [2])
        var actions: [PhysicalCell] = []
        target.onWandHomeInput = { actions.append($0); return true }
        target.onAppSpecificInput = { _, _, _, _, _ in XCTFail("not a Chrome mouse action"); return false }
        target.handle(.init(action: .select, source: .wand, physicalCell: .wandYouTubePlayPause, phase: .press))
        XCTAssertTrue(actions.isEmpty)
        XCTAssertFalse(target.wandAccepted(.wandYouTubePlayPause))
        target.handle(.init(action: .select, source: .wand, physicalCell: .wandYouTubePlayPause, phase: .release))
        XCTAssertEqual(actions, [.wandYouTubePlayPause])
        XCTAssertTrue(target.wandAccepted(.wandYouTubePlayPause), "so the hold that opened the HUD can close it")
    }

    func testHomePlaybackNeedsItsOwnPairBeyondVolume() {
        let home = coordinator()
        var actions: [PhysicalCell] = []
        home.onWandHomeInput = { actions.append($0); return true }
        func send(_ cell: PhysicalCell, _ phase: ModePickerCommand.Phase) {
            home.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: phase))
        }
        send(.wandYouTubePlayPause, .press)
        send(.wandYouTubeVolume, .press)
        send(.wandYouTubeVolume, .release)
        send(.wandYouTubePlayPause, .release)
        XCTAssertTrue(actions.isEmpty)
        send(.wandYouTubePlayPause, .press)
        XCTAssertTrue(actions.isEmpty)
        send(.wandYouTubePlayPause, .release)
        send(.wandYouTubePlayPause, .release)
        XCTAssertEqual(actions, [.wandYouTubePlayPause])
    }

    func testARefusedOrStalePressDoesNothing() {
        let home = coordinator()
        home.onWandHomeInput = { _ in XCTFail("stale outer action"); return false }
        for cell in [PhysicalCell.wandYouTubeVolume, .wandYouTubePlayPause] {
            home.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
        }
        let refused = coordinator(open: [2])
        refused.onWandHomeInput = { _ in false }
        refused.handle(.init(action: .select, source: .wand, physicalCell: .wandYouTubePlayPause, phase: .release))
        XCTAssertFalse(refused.wandAccepted(.wandYouTubePlayPause), "the HUD stays open and says so")
        for (app, page) in [(AppSpecificTarget.codex, 2), (.chrome, 9), (.chrome, 12)] {
            let stale = coordinator(app, open: [page])
            stale.onWandHomeInput = { _ in XCTFail("this page has no such card"); return true }
            stale.handle(.init(action: .select, source: .wand, physicalCell: .wandYouTubePlayPause, phase: .release))
        }
    }

    func testReachingVolumeReleasesTemporaryTwoTimesWithoutLockOrPlayback() {
        let target = coordinator()
        target.exit(reason: .userRequested)
        var events: [String] = []
        target.onAppSpecificInput = { _, _, _, phase, _ in events.append("2× \(phase)"); return true }
        target.onWandHomeInput = { cell in events.append(cell == .wandYouTubePlayPause ? "play/pause" : "other"); return true }
        let control = WandPersistentController(target: target, scheduler: ManualTickScheduler(), clock: ManualClock(now: 100))
        control.handle(.init(.open, id: "open-1-wand"))
        control.handle(.init(.navigate, id: "hold-1-wand"))
        control.handle(.init(.qualify, id: "hold-1-wand", sequence: 1))
        for (sequence, cell) in [PhysicalCell.youtubeScrubWheelControl, .wandSpeed, .wandYouTubeVolume].enumerated() {
            let goal = WandRadialNavigator.restingPosition(of: cell, in: target.wandRadialLayout)
            control.handle(.init(.motion, id: "hold-1-wand", sequence: sequence + 2, x: goal.x, y: goal.y))
            XCTAssertEqual(control.focusedCell, cell)
        }
        control.handle(.init(.park, id: "hold-1-wand", sequence: 9))
        control.handle(.init(.choose, id: "choose-1-wand"))
        control.handle(.init(.choose, id: "choose-1-wand"))
        XCTAssertEqual(events, ["2× press", "2× release"])
        XCTAssertTrue(control.isOpen)
        XCTAssertEqual(control.armedCell, .wandYouTubeVolume)
    }
}

/// The Wand Receiver's Debug switch for the colours, on the existing channel.
final class WandHUDAppearanceTests: XCTestCase {
    func testHUDBackgroundsRespectBothChoicesAndOldPackets() throws {
        let prefix = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true,"natureTrail":"#
        for ivy in [true, false] {
            let packet = prefix + String(ivy)
            XCTAssertEqual(try decode(packet + "}")?.hudBackgrounds, ivy)
            for pictures in [true, false] {
                for motion in [true, false] {
                    let json = packet + #","calmHUDScenes":true,"hudAnimations":"# + String(motion) +
                        #","hudBackgrounds":"# + String(pictures) + "}"
                    let state = try XCTUnwrap(decode(json))
                    XCTAssertEqual(state.hudBackgrounds, pictures)
                    XCTAssertEqual(state.natureTrail, ivy)
                    XCTAssertEqual(state.hudAnimations, motion)
                    XCTAssertTrue(state.calmHUDScenes)
                }
            }
            for invalid in ["1", "0", "null", #""true""#, "[]"] {
                XCTAssertThrowsError(try decode(packet + #","hudBackgrounds":"# + invalid + "}"))
            }
        }
    }

    func testHUDAnimationsMasterNeverRewritesIndependentSettings() throws {
        let base = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true,"aimPercent":125,"smoothHUDSelection":true,"calmHUDScenes":true,"natureTrail":true,"trailIntensity":3"#
        let original = WandHUDAppearanceCommand(newColors: true, aimPercent: 125, trailIntensity: 3,
            smoothHUDSelection: true, natureTrail: true, calmHUDScenes: true)
        XCTAssertEqual(try decode(base + "}"), original)
        XCTAssertEqual(try decode(base + #","hudAnimations":true}"#), original)
        XCTAssertEqual(try decode(base + #","hudAnimations":false}"#),
            .init(newColors: true, aimPercent: 125, trailIntensity: 3, smoothHUDSelection: true,
                  natureTrail: true, calmHUDScenes: true, hudAnimations: false))
        for invalid in ["1", "0", "null", #""false""#] {
            XCTAssertThrowsError(try decode(base + #","hudAnimations":"# + invalid + "}"))
        }
    }

    func testCalmerScenesRequireABooleanAndOldReceiversKeepTheirFullPictures() throws {
        let prefix = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true,"aimPercent":125,"natureTrail":true"#
        let old = WandHUDAppearanceCommand(newColors: true, aimPercent: 125, natureTrail: true)
        XCTAssertEqual(try decode(prefix + "}"), old)
        XCTAssertEqual(try decode(prefix + #","calmHUDScenes":false}"#), old)
        XCTAssertEqual(try decode(prefix + #","calmHUDScenes":true}"#),
                       .init(newColors: true, aimPercent: 125, natureTrail: true, calmHUDScenes: true))
        for invalid in ["1", "0", "null", #""true""#] {
            XCTAssertThrowsError(try decode(prefix + #","calmHUDScenes":"# + invalid + "}"))
        }
        let independent = try XCTUnwrap(decode(#"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":false,"calmHUDScenes":true}"#))
        XCTAssertTrue(independent.calmHUDScenes)
        XCTAssertFalse(independent.natureTrail)
    }

    func testNatureDecorationIsOptInAndIndependentOfNavigation() throws {
        let base = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true,"aimPercent":125,"trailIntensity":3,"smoothHUDSelection":true"#
        let prefix = base + #","natureTrail":"#
        let legacy = WandHUDAppearanceCommand(newColors: true, aimPercent: 125, trailIntensity: 3, smoothHUDSelection: true)
        XCTAssertFalse(legacy.natureTrail)
        XCTAssertEqual(try decode(base + "}"), legacy)
        XCTAssertEqual(try decode(prefix + "false}"), legacy)
        XCTAssertEqual(try decode(prefix + "true}"), .init(newColors: true, aimPercent: 125, trailIntensity: 3,
                                                         smoothHUDSelection: true, natureTrail: true))
        for invalid in ["1", "0", "null", #""true""#] {
            XCTAssertThrowsError(try decode(prefix + invalid + "}"))
        }
    }

    func testSmoothHUDSelectionIsOptInAndRequiresARealBoolean() throws {
        let base = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":false,"aimPercent":125,"keepFollowUpsOpen":true,"movable":true"#
        let prefix = base + #","smoothHUDSelection":"#
        let legacy = WandHUDAppearanceCommand(newColors: false, aimPercent: 125, keepFollowUpsOpen: true)
        XCTAssertFalse(legacy.smoothHUDSelection)
        XCTAssertEqual(try decode(base + "}"), legacy)
        XCTAssertEqual(try decode(prefix + "false}"), legacy)
        XCTAssertEqual(try decode(prefix + "true}"), .init(newColors: false, aimPercent: 125,
                                                         keepFollowUpsOpen: true, smoothHUDSelection: true))
        for invalid in ["1", "0", "null", #""true""#] {
            XCTAssertThrowsError(try decode(prefix + invalid + "}"))
        }
    }

    func testOpeningFollowUpPolicyIsOptionalAndOnlyAcceptsBooleans() throws {
        let prefix = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":false,"keepFollowUpsOpen":"#
        XCTAssertEqual(try decode(prefix + "true}"), .init(newColors: false, keepFollowUpsOpen: true))
        XCTAssertEqual(try decode(prefix + "false,\"aimPercent\":125}"), .init(newColors: false, aimPercent: 125, keepFollowUpsOpen: false))
        for invalid in ["1","0","null","\"true\""] {
            XCTAssertThrowsError(try decode(prefix + invalid + "}"))
        }
    }

    private func decode(_ json: String) throws -> WandHUDAppearanceCommand? {
        try WandHUDAppearanceCommand.decodeIfPresent(Data(json.utf8))
    }

    func testOldReceiversCanMoveTheMenuAndNewOnesCanOptOut() throws {
        let appearance = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true"#
        XCTAssertEqual(try decode(appearance + "}")?.movable, true)
        XCTAssertEqual(try decode(appearance + #","movable":false}"#)?.movable, false)
        XCTAssertThrowsError(try decode(appearance + #","movable":1}"#))
    }

    func testTrailIntensityIsIndependentOfAimAndHasAnOffFallback() throws {
        func packet(_ value: String) -> String {
            #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":false,"aimPercent":125,"trailIntensity":\#(value)}"#
        }
        for level in 0...3 {
            XCTAssertEqual(try decode(packet(String(level))), .init(newColors:false,aimPercent:125,trailIntensity:level))
        }
        for invalid in ["true","null","-1","4","1.5","1e30","\"2\""] {
            XCTAssertThrowsError(try decode(packet(invalid)), invalid)
        }
        XCTAssertEqual(try decode(#"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true}"#)?.trailIntensity, 0)
    }

    func testTheAimSettingIsOptionalStrictAndIndependentFromColours() throws {
        func packet(_ value:String) -> String {
            #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":false,"aimPercent":\#(value)}"#
        }
        for value in [50,100,125,200] {
            XCTAssertEqual(try decode(packet(String(value))), .init(newColors:false,aimPercent:value))
        }
        for value in ["true","null","49","201","125.5","1e30","\"125\""] {
            XCTAssertThrowsError(try decode(packet(value)), value)
        }
    }

    func testTheReceiverPacketTurnsTheNewColoursOnAndOff() throws {
        for value in [true, false] {
            let packet = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":\#(value)}"#
            XCTAssertEqual(try decode(packet), WandHUDAppearanceCommand(newColors: value))
            XCTAssertThrowsError(try WandPersistentCommand.decodeIfPresent(Data(packet.utf8)), "it is never a gesture")
        }
    }

    func testAMalformedPacketIsRefusedNotGuessed() {
        let start = #"{"command":"agentic_mouse_wand_control","phase":"appearance","#
        for rest in [#""version":1}"#, #""version":1,"newColors":1}"#, #""version":1,"newColors":0}"#,
                     #""version":1,"newColors":"true"}"#, #""version":1,"newColors":null}"#,
                     #""version":2,"newColors":true}"#, #""version":true,"newColors":true}"#, #""newColors":true}"#,
                     #""version":1,"newColors":true,"id":"abc-1-wand"}"#, #""version":1,"newColors":true,"seq":1}"#] {
            XCTAssertThrowsError(try decode(start + rest), rest)
        }
    }

    func testEveryOtherPacketIsLeftForItsOwnDecoder() throws {
        for packet in [#"{"command":"agentic_mouse_wand_control","version":1,"phase":"open","id":"open-0001-wand"}"#,
                       #"{"command":"something_else","version":1,"phase":"appearance","newColors":true}"#, "[]", "not json"] {
            XCTAssertNil(try decode(packet), packet)
        }
    }

    // MARK: The colours

    private var accents: [ScimitarKit.RGBColor] {
        var cards = ModePickerCoordinator.keysLegend(for: .wand)
        cards += ModePickerCoordinator.modesLegend(for: .wand)
        cards += ModePickerCoordinator.extraUtilitiesLegend(for: .wand)
        cards += DefaultMapLegend.snapshot(source: .wand).legend
        for target in AppSpecificTarget.allCases { cards += target.definition.legend }
        return Array(Set(cards.map(\.accent)).union(cards.compactMap(\.destinationModeAccent)))
    }

    func testWordsReadOnEveryCard() {
        for accent in accents {
            let action = ModeHUDCardColors.wand(actionAccent: accent)
            XCTAssertFalse(action.usesStrongDestinationFill)
            XCTAssertGreaterThanOrEqual(action.fill.contrast(with: action.foreground), 4.5, "\(accent)")
            let door = ModeHUDCardColors.wand(actionAccent: .white, destinationModeAccent: accent)
            XCTAssertTrue(door.usesStrongDestinationFill)
            XCTAssertGreaterThanOrEqual(door.fill.contrast(with: door.foreground), 4.5, "\(accent)")
            XCTAssertGreaterThan(door.border.contrast(with: door.fill), 1.5, "its edge shows")
            XCTAssertGreaterThan(action.border.contrast(with: action.fill), 1.5, "its edge shows")
        }
    }

    /// The point of the new scheme: no card glares or sinks beside another,
    /// and each keeps its own hue.
    func testActionsShareOneDepthAndKeepTheirHue() {
        for accent in accents {
            let before = ScimitarKit.RGBColor.Perceptual(accent)
            let after = ScimitarKit.RGBColor.Perceptual(ModeHUDCardColors.wand(actionAccent: accent).fill)
            XCTAssertEqual(after.lightness, 0.43, accuracy: 0.015, "\(accent)")
            guard before.chroma > 0.05, after.chroma > 0.05 else { continue }
            XCTAssertEqual(cos(after.hue - before.hue), 1, accuracy: 0.01, "\(accent) keeps its hue")
        }
    }

    func testContrastMatchesTheKnownEnds() {
        XCTAssertEqual(ScimitarKit.RGBColor.white.contrast(with: .black), 21, accuracy: 0.01)
        XCTAssertEqual(ScimitarKit.RGBColor.white.contrast(with: .white), 1, accuracy: 1e-9)
    }
}
