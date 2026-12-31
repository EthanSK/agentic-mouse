import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

final class WandGestureEditorTests: XCTestCase {
    @MainActor
    func testWandGestureLibraryRendersInBothAppearances() throws {
        for scheme in [ColorScheme.dark, .light] {
            let root = WandGestureEditor(library: .constant(.init())).background(Color(nsColor: .windowBackgroundColor)).environment(\.colorScheme, scheme)
            let view = NSHostingView(rootView: root)
            view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
            let size = view.fittingSize
            XCTAssertEqual(size, NSSize(width: 588, height: 524))
            view.frame = CGRect(origin: .zero, size: size)
            view.layoutSubtreeIfNeeded()
            XCTAssertNotNil(NSImage(systemSymbolName: "arrow.left.and.right", accessibilityDescription: nil))
            guard let output = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] else { continue }
            let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(
                to: URL(fileURLWithPath: output).appendingPathComponent("gestures-\(scheme == .dark ? "dark" : "light").png"))
        }
    }
}
