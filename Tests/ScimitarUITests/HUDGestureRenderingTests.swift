import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

final class HUDGestureRenderingTests: XCTestCase {
    /// Export the real coordinator's mode identities on both desktop tones;
    /// never infer the active perimeter by relabelling a Default snapshot. — GPT-6.1 Sol
    @MainActor
    func testModePaletteRendersFromActualCoordinatorSnapshots() throws {
        for source in [MouseSource.corsair, .razer, .wand] {
            let hud = RecordingModeHUDPresenter()
            let coordinator = ModePickerCoordinator(
                lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                log: Log(category: "test", sink: NullLogSink())
            )
            var snapshots: [(String, ModeHUDSnapshot)] = [("default", DefaultMapLegend.snapshot(source: source))]
            if source == .wand {
                coordinator.enterWandHome(source: source)
                snapshots.append(("home", try XCTUnwrap(hud.snapshots.last)))
                coordinator.shutdown()
            }
            coordinator.enterKeys(source: source)
            snapshots.append(("keyboard", try XCTUnwrap(hud.snapshots.last)))
            XCTAssertEqual(hud.snapshots.last?.accent, ModePickerCoordinator.keysAccent)
            coordinator.shutdown()
            coordinator.enter(source: source)
            snapshots.append(("utilities", try XCTUnwrap(hud.snapshots.last)))
            XCTAssertEqual(hud.snapshots.last?.accent, ModePickerCoordinator.accent)
            coordinator.handle(.init(action: .select, source: source, physicalCell: .extraUtilitiesSelector, phase: .press))
            snapshots.append(("extra", try XCTUnwrap(hud.snapshots.last)))
            XCTAssertEqual(hud.snapshots.last?.accent, ModePickerCoordinator.extraUtilitiesAccent)
            for (name, snapshot) in snapshots {
                for (tone, background) in [("dark", 0.11), ("light", 0.94)] {
                    let model = ModeHUDViewModel(source: source)
                    model.apply(snapshot)
                    let renderer = ImageRenderer(content: ModeHUDView(model: model, usesNativeGlass: false)
                        .environment(\.colorScheme, tone == "dark" ? .dark : .light)
                        .background(Color(white: background)))
                    renderer.scale = 2
                    let image = try XCTUnwrap(renderer.nsImage)
                    XCTAssertGreaterThan(image.size.width, 100)
                    if let directory = ProcessInfo.processInfo.environment["HUD_GESTURE_VISUAL_OUTPUT"] {
                        try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
                        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
                        try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(
                            to: URL(fileURLWithPath: directory).appendingPathComponent("palette-\(source.rawValue)-\(name)-\(tone).png")
                        )
                    }
                }
            }
        }
    }

    @MainActor
    func testGestureCardsRenderAcrossGridPages() throws {
        var snapshots:[(String,ModeHUDSnapshot)]=[]
        for source in [MouseSource.corsair,.razer] {
            snapshots.append(("default-\(source.rawValue)",DefaultMapLegend.snapshot(source:source)))
            for (name,legend) in [
                ("utility",ModePickerCoordinator.modesLegend(for:source)),
                ("extra",ModePickerCoordinator.extraUtilitiesLegend(for:source)),
                ("keys",ModePickerCoordinator.keysLegend(for:source)),
                ("chrome",ChromeMode.definition.legend),
                ("codex",CodexMode.definition.legend)
            ] {
                var snapshot=DefaultMapLegend.snapshot(source:source)
                snapshot.legend=legend;snapshot.modeTitle=name;snapshot.presentationStyle = .boldOpaque
                snapshots.append(("\(name)-\(source.rawValue)",snapshot))
            }
        }
        for (name,snapshot) in snapshots {
            let model=ModeHUDViewModel(source:snapshot.source)
            model.apply(snapshot)
            let renderer=ImageRenderer(content:ModeHUDView(model:model,usesNativeGlass:false).environment(\.colorScheme,.dark).background(Color(white:0.11)))
            renderer.scale=2
            let image=try XCTUnwrap(renderer.nsImage,name)
            XCTAssertGreaterThan(image.size.width,100,name)
            if let directory=ProcessInfo.processInfo.environment["HUD_GESTURE_VISUAL_OUTPUT"] {
                try FileManager.default.createDirectory(atPath:directory,withIntermediateDirectories:true)
                let bitmap=try XCTUnwrap(NSBitmapImageRep(data:XCTUnwrap(image.tiffRepresentation)))
                try XCTUnwrap(bitmap.representation(using:.png,properties:[:])).write(to:URL(fileURLWithPath:directory).appendingPathComponent(name+".png"))
            }
        }
    }
}
