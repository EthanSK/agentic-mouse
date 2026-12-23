import AppKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// Ethan's create-chat status (double-clicking the speech button) reuses the review reminder's slot.
@MainActor
final class WandCreatingChatIndicatorTests: XCTestCase {
    func testRenderStatusCapsulesForVisualInspection() throws {
        guard let path = ProcessInfo.processInfo.environment["AGENTIC_MOUSE_WAND_STATUS_RENDER"] else {
            throw XCTSkip("opt-in visual artifact")
        }
        let view = VStack(spacing: 18) {
            WandReviewIndicatorView(content: .review("changes"))
            WandReviewIndicatorView(content: .review("files"))
            WandReviewIndicatorView(content: .creatingChat)
            WandReviewIndicatorView(content: .repeatKeysHint)
            WandReviewIndicatorView(content: .review("changes"), maximumWidth: 420)
            WandReviewIndicatorView(content: .review("files"), maximumWidth: 420)
            WandReviewIndicatorView(content: .review("changes"), maximumWidth: 300)
            WandReviewIndicatorView(content: .review("files"), maximumWidth: 300)
        }.padding(24).background(Color(white: 0.14))
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.nsImage)
        let representation = try XCTUnwrap(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        let data = try XCTUnwrap(representation.representation(using: .png, properties: [:]))
        try data.write(to: URL(fileURLWithPath: path))
    }

    private func indicator() throws -> WandReviewIndicator {
        guard NSScreen.main != nil else { throw XCTSkip("no screen") }
        return WandReviewIndicator(screenProvider:{NSScreen.main},present:{_ in})
    }

    func testCreatingChatShowsAloneAndHidesWithNoReview() throws {
        let slot = try indicator()
        slot.setCreatingChat(true)
        XCTAssertEqual(slot.currentContent, .creatingChat)
        XCTAssertTrue(slot.isVisible)
        slot.setCreatingChat(false)
        XCTAssertNil(slot.currentContent)
        XCTAssertFalse(slot.isVisible)
    }

    func testCreatingChatCoversThenRestoresTheLatestReviewSelection() throws {
        let slot = try indicator()
        slot.update(mode: "changes")
        XCTAssertEqual(slot.currentContent, .review("changes"))
        slot.setCreatingChat(true)
        XCTAssertEqual(slot.currentContent, .creatingChat)
        slot.update(mode: "files")
        XCTAssertEqual(slot.currentContent, .creatingChat, "review changes wait underneath")
        slot.setCreatingChat(false)
        XCTAssertEqual(slot.currentContent, .review("files"))
        slot.update(mode: nil)
        XCTAssertFalse(slot.isVisible)
    }

    func testClearedReviewDuringCreatingChatHidesAfterward() throws {
        let slot = try indicator()
        slot.update(mode: "changes"); slot.setCreatingChat(true); slot.update(mode: nil)
        XCTAssertEqual(slot.currentContent, .creatingChat)
        slot.setCreatingChat(false)
        XCTAssertFalse(slot.isVisible)
        XCTAssertEqual(WandReviewIndicatorView(mode: "files").mode, "files", "existing review initializer still works")
    }

    func testRepeatHintSitsBetweenCreatingChatAndReview() throws {
        let slot = try indicator()
        slot.update(mode: "changes")
        slot.setRepeatKeysHint(true)
        XCTAssertEqual(slot.currentContent, .repeatKeysHint)
        slot.setCreatingChat(true)
        XCTAssertEqual(slot.currentContent, .creatingChat, "Creating chat… wins")
        slot.setCreatingChat(false)
        XCTAssertEqual(slot.currentContent, .repeatKeysHint)
        slot.setRepeatKeysHint(false)
        XCTAssertEqual(slot.currentContent, .review("changes"), "the review selection returns")
        slot.update(mode: nil)
        XCTAssertFalse(slot.isVisible)
    }

    func testRepeatHintAloneShowsAndHides() throws {
        let slot = try indicator()
        slot.setRepeatKeysHint(true)
        XCTAssertEqual(slot.currentContent, .repeatKeysHint)
        XCTAssertTrue(slot.isVisible)
        slot.setRepeatKeysHint(false)
        XCTAssertNil(slot.currentContent)
        XCTAssertFalse(slot.isVisible)
    }

    func testReviewReminderNamesItsDoubleClickDestinationAndOnlyItGrows() throws {
        XCTAssertEqual(WandReviewIndicatorView.toggleDestination(for: "changes"), "Stage files")
        XCTAssertEqual(WandReviewIndicatorView.toggleDestination(for: "files"), "Review changes")
        let review = WandReviewIndicatorView.size(for: .review("changes"))
        let status = WandReviewIndicatorView.size(for: .creatingChat)
        XCTAssertGreaterThan(review.height, status.height, "the subtitle line gets just enough room")
        let slot = try indicator()
        slot.update(mode: "changes")
        slot.update(mode: "files")
        XCTAssertEqual(slot.currentContent, .review("files"), "toggling swaps content in the same slot")
    }

    func testReviewReminderKeepsTheInstructionsAndTheOtherModeAsDestination() {
        let changes = WandIndicatorContent.review("changes"), files = WandIndicatorContent.review("files")
        XCTAssertEqual(changes.title, "Review changes")
        XCTAssertEqual(changes.hintRows(compact: false).flatMap { $0 }, ["Circle clockwise or anticlockwise to add; reverse to remove",
                                     "Hold to stage selection", "Single click to exit",
                                     "Double-click for Stage files mode"])
        XCTAssertEqual(files.title, "Stage files")
        XCTAssertEqual(files.hintRows(compact: false).flatMap { $0 }, ["Circle clockwise or anticlockwise to add; reverse to remove",
                                   "Hold to stage selection", "Single click to exit",
                                   "Double-click for Review changes mode"])
        XCTAssertEqual(WandIndicatorContent.creatingChat.hintRows(compact: false).flatMap { $0 }, [])
        XCTAssertEqual(WandIndicatorContent.repeatKeysHint.hintRows(compact: false).flatMap { $0 }, [])
        for content in [changes, files, .creatingChat, .repeatKeysHint] as [WandIndicatorContent] {
            for text in [content.title] + content.hintRows(compact: false).flatMap({ $0 }) {
                XCTAssertFalse(text.contains("("), "no bracketed hint: \(text)")
                XCTAssertFalse(text.lowercased().contains("commit"), "staging is never called commit: \(text)")
                XCTAssertFalse(text.lowercased().contains("whether"), text)
            }
        }
    }

    func testEveryLineFitsItsPillAtFullSizeWithTheSmallerSubtitle() {
        typealias V = WandReviewIndicatorView
        // Lounging distance: large title; the subtitle is smaller but readable.
        XCTAssertGreaterThanOrEqual(V.titleSize, 20)
        XCTAssertLessThan(V.detailSize, V.titleSize)
        XCTAssertGreaterThanOrEqual(V.detailSize, 14)
        for content in [WandIndicatorContent.review("changes"), .review("files")] {
            let natural = V.layout(for: content)
            XCTAssertEqual(natural.rows.map(\.count), [1, 2, 1])
            XCTAssertEqual(natural.titleScale, 1)
            XCTAssertEqual(natural.hintScale, 1)
            XCTAssertLessThan(natural.size.width, 550)
            XCTAssertLessThan(natural.size.height, 125)
        }
        for status in [WandIndicatorContent.creatingChat, .repeatKeysHint] {
            let layout = V.layout(for: status)
            XCTAssertEqual(layout.size.height, V.singleLineHeight)
            XCTAssertGreaterThanOrEqual(layout.inset, layout.size.height, "Leave the natural ends clear for the animated marks.")
            XCTAssertTrue(layout.rows.isEmpty)
        }
        XCTAssertGreaterThan(V.hintLineWidth(["A", "B"]), V.hintLineWidth(["A"]) + V.hintLineWidth(["B"]), "the dot and its gaps take room")
    }

    func testTheFullTitleAndActualSymbolFitInsideTheNotice() {
        for content in [WandIndicatorContent.repeatKeysHint, .creatingChat, .review("changes"), .review("files")] {
            for width: CGFloat in [1024, 300, 242] {
                let layout = WandReviewIndicatorView.layout(for: content, maximumWidth: width)
                let notice = WandReviewIndicatorView(content: content, maximumWidth: width)
                let line = NSHostingView(rootView: notice.titleLine(scale: layout.titleScale).fixedSize())
                XCTAssertLessThanOrEqual(line.fittingSize.width, layout.size.width - layout.inset * 2,
                                         "The full title must fit with its real SF Symbol: \(content.title)")
            }
        }
    }

    func testSeparatorDotSitsOnTheSubtitleTextCentre() {
        typealias V = WandReviewIndicatorView
        let font = V.detailFont
        // Centre of the lowercase-and-capital body (half way up between the
        // x-height and cap-height centres), measured from the baseline.
        let textCentre = (font.xHeight + font.capHeight) / 4
        // SwiftUI centres the dot on the line box; `dotLift` moves it there.
        let boxCentre = (font.ascender + font.descender) / 2
        XCTAssertEqual(boxCentre + V.dotLift, textCentre, accuracy: 0.25)
        XCTAssertGreaterThan(V.dotDiameter, 3)
        XCTAssertLessThan(V.dotDiameter, font.xHeight / 1.5, "a dot, not a bullet")
    }

    /// The pill's width never exceeds the visible screen; placement still centres it.
    func testPillFrameStaysOnANarrowScreen() {
        typealias V = WandReviewIndicatorView
        for content in [WandIndicatorContent.review("changes"), .review("files")] {
            let instructions = content.hintRows(compact: false).flatMap { $0 }.joined(separator: " ")
            for width: CGFloat in [1440, 1024, 500, 420, 300] {
                let plan = V.layout(for: content, maximumWidth: width)
                let room = plan.size.width - 2 * plan.inset
                XCTAssertLessThanOrEqual(plan.size.width, width)
                XCTAssertEqual(plan.rows.flatMap { $0 }.joined(separator: " "), instructions)
                XCTAssertEqual(plan.rows.count, width >= 420 ? 3 : 5)
                XCTAssertGreaterThanOrEqual(V.detailSize * plan.hintScale, 12, "width \(width)")
                XCTAssertLessThanOrEqual(V.titleLineWidth(content.title, scale: plan.titleScale), room)
                for row in plan.rows {
                    XCTAssertLessThanOrEqual(V.hintLineWidth(row, scale: plan.hintScale), room)
                }
                if ProcessInfo.processInfo.environment["AGENTIC_MOUSE_WAND_STATUS_RENDER"] != nil {
                    print(content.title, width, plan.size, plan.rows.count, V.detailSize * plan.hintScale)
                }
            }
        }
        let size = V.size(for: .review("files"), maximumWidth: 300)
        let frame = WandHUDPlacement.frame(size: size, visible: NSRect(x: 0, y: 0, width: 324, height: 600), recorderFrames: [])
        XCTAssertGreaterThanOrEqual(frame.minX, 0)
        XCTAssertLessThanOrEqual(frame.maxX, 324)
    }
}
