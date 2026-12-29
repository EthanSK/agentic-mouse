import CoreGraphics
import Foundation
@testable import ScimitarUI
import XCTest

final class WandIvyPhotoTests: XCTestCase {
    func testRealLeavesUseTheScanAndReuseTheirCanopy() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Resources/Hedera.jpg")
        let context = try XCTUnwrap(CGContext(data: nil, width: 48, height: 16, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let blank = try XCTUnwrap(context.makeImage())
        let art = try XCTUnwrap(WandIvyArt(blank, scanURL: url))
        XCTAssertEqual(art.leaves.count, 3)
        for leaf in art.leaves {
            let data = try XCTUnwrap(leaf.image.dataProvider?.data)
            let bytes = try XCTUnwrap(CFDataGetBytePtr(data))
            func alpha(_ x: Int, _ y: Int) -> UInt8 { bytes[y * leaf.image.bytesPerRow + x * 4 + 3] }
            XCTAssertEqual(alpha(0, 0), 0)
            XCTAssertEqual(alpha(479, 383), 0)
            XCTAssertEqual(alpha(240, 150), 255)
        }
        let wheel = try XCTUnwrap(art.canopy(count: 12))
        XCTAssertTrue(wheel === art.canopy(count: 12))
        XCTAssertFalse(wheel === art.canopy(count: 10))
        XCTAssertEqual(try XCTUnwrap(WandIvyArt(blank, scanURL: nil)).leaves.count, 0)
    }
}
