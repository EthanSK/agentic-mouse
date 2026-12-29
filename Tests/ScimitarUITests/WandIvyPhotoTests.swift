import CoreGraphics
import Foundation
import QuartzCore
import Metal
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

    private func makeArt(photos: Bool) throws -> WandIvyArt {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let context = try XCTUnwrap(CGContext(data: nil, width: 48, height: 16, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let blank = try XCTUnwrap(context.makeImage())
        let scan = root.appendingPathComponent("Resources/Hedera.jpg")
        return try XCTUnwrap(WandIvyArt(blank, scanURL: photos ? scan : nil))
    }

    private func poses(_ leaf: WandIvyGrowth.Leaf) throws -> [(time: Double, pose: CATransform3D)] {
        let values = try XCTUnwrap(leaf.breeze.values as? [NSValue])
        let times = try XCTUnwrap(leaf.breeze.keyTimes)
        XCTAssertEqual(values.count, times.count)
        return zip(times, values).map { ($0.doubleValue * leaf.breeze.duration, $1.caTransform3DValue) }
    }

    func testLooseLeavesLeaveNoGhostInTheCanopy() throws {
        let art = try makeArt(photos: true)
        let growth = try XCTUnwrap(art.growth(count: 12))
        XCTAssertTrue(growth === art.growth(count: 12))
        XCTAssertTrue(growth.still === art.canopy(count: 12))
        XCTAssertTrue((20...60).contains(growth.loose.count), "\(growth.loose.count)")

        let still = growth.still
        let data = try XCTUnwrap(still.dataProvider?.data)
        let canopy = try XCTUnwrap(CFDataGetBytePtr(data))
        var clear = 0
        for leaf in growth.loose {
            // Whole points at 2x keep a resting leaf on its original pixels.
            XCTAssertEqual(leaf.frame, leaf.frame.integral)
            XCTAssertEqual(leaf.image.width, Int(leaf.frame.width * 2))
            XCTAssertTrue(leaf.frame.contains(leaf.root))
            let picture = try XCTUnwrap(leaf.image.dataProvider?.data)
            let bytes = try XCTUnwrap(CFDataGetBytePtr(picture))
            let left = Int(leaf.frame.minX * 2), top = still.height - Int(leaf.frame.maxY * 2)
            var bare = 0
            for y in 0..<leaf.image.height {
                for x in 0..<leaf.image.width where bytes[y * leaf.image.bytesPerRow + x * 4 + 3] == 255 {
                    if canopy[(top + y) * still.bytesPerRow + (left + x) * 4 + 3] < 40 { bare += 1 }
                }
            }
            if bare > 20 { clear += 1 }
        }
        // One may lie wholly over its neighbours. Most hang out over nothing.
        XCTAssertGreaterThan(clear, growth.loose.count / 2)
    }

    func testBreezeKeepsEveryPetioleAndNeverMovesInStep() throws {
        for photos in [true, false] {
            let art = try makeArt(photos: photos)
            let growth = try XCTUnwrap(art.growth(count: 12))
            XCTAssertFalse(growth.loose.isEmpty)
            var peaks = Set<Int>(), leftward = 0, rightward = 0
            for leaf in growth.loose {
                let keys = try poses(leaf)
                XCTAssertEqual(leaf.breeze.keyPath, "transform")
                XCTAssertEqual(leaf.breeze.repeatCount, .infinity)
                XCTAssertEqual(keys.first?.time, 0)
                XCTAssertEqual(try XCTUnwrap(keys.last).time, leaf.breeze.duration, accuracy: 1e-9)
                XCTAssertTrue(CATransform3DIsIdentity(try XCTUnwrap(keys.first).pose))
                XCTAssertTrue(CATransform3DIsIdentity(try XCTUnwrap(keys.last).pose))

                var longest = 0.0, most = 0.0, when = 0.0
                for (before, after) in zip(keys, keys.dropFirst()) {
                    XCTAssertLessThan(before.time, after.time)
                    if CATransform3DIsIdentity(before.pose) && CATransform3DIsIdentity(after.pose) {
                        longest = max(longest, after.time - before.time)
                    }
                }
                for key in keys {
                    // The petiole stays on the vine and the picture stays flat.
                    XCTAssertEqual(key.pose.m41, 0)
                    XCTAssertEqual(key.pose.m42, 0)
                    XCTAssertTrue(CATransform3DIsAffine(key.pose))
                    let lean = Double(key.pose.m12 - key.pose.m21) / 2
                    XCTAssertLessThan(abs(lean), 0.32)
                    if key.time < leaf.breeze.duration / 3, abs(lean) > abs(most) { most = lean; when = key.time }
                }
                XCTAssertGreaterThan(longest, 0.4, "Every leaf needs a real rest")
                peaks.insert(Int(when * 10))
                if most > 0 { leftward += 1 } else if most < 0 { rightward += 1 }
            }
            XCTAssertGreaterThan(peaks.count, min(12, growth.loose.count / 2))
            XCTAssertGreaterThan(leftward, 0)
            XCTAssertGreaterThan(rightward, 0)
        }
    }

    func testWindReachesTheHUDPromptlyAndMovesThroughQuieterSpells() throws {
        let art = try makeArt(photos: true)
        for count in [10, 12] {
            let growth = try XCTUnwrap(art.growth(count: count))
            XCTAssertLessThanOrEqual(growth.loose.count, 60)
            let duration = try XCTUnwrap(growth.loose.first).breeze.duration
            let ticks = Int(duration * 10)
            var angles = [[Double]]()
            for leaf in growth.loose {
                var swing = Array(repeating: 0.0, count: ticks + 1)
                for key in try poses(leaf) {
                    let m = key.pose
                    // Extract the rotation separately from the leaf's flutter.
                    swing[Int((key.time * 10).rounded())] = atan2(m.m12 - m.m21, m.m11 + m.m22) * 180 / .pi
                }
                angles.append(swing)
            }
            let lead = Int(WandIvyBreeze.openingLead * 10)
            let rim = WandWheelMetrics.outerRadius
            let mid = WandWheelMetrics.wheelSize / 2
            for opening in stride(from: 0, to: ticks, by: ticks / 3) {
                let moving = angles.indices.filter { i in
                    let t = opening + lead
                    return abs(angles[i][t + 3] - angles[i][t]) >= 3
                }
                let outer = moving.filter {
                    let p = growth.loose[$0].root
                    return hypot(p.x - mid, p.y - mid) > rim - 6
                }
                XCTAssertGreaterThanOrEqual(outer.count, 4)
                XCTAssertGreaterThanOrEqual(moving.count - outer.count, 3)
                XCTAssertGreaterThanOrEqual(moving.count, growth.loose.count / 3)
                XCTAssertTrue(angles.contains { abs($0[opening + 5]) > 3 },
                              "The first gust should be visible in half a second on every opening")
            }
            let visible = (0...ticks - 5).filter { t in
                angles.filter { abs($0[t + 5] - $0[t]) > 2 }.count >= 5
            }
            XCTAssertGreaterThan(visible.count, ticks * 4 / 5,
                                "A whole wheel should not look still between gusts")
        }
    }

    func testNewWildlifeAppearsWithoutAddingMoreRidersOrTouchingTheLabels() throws {
        let sheets = WandIvyVisitor.sheets
        XCTAssertEqual(sheets.count, 4, "The original ladybird uses the Receiver atlas")
        XCTAssertLessThan(sheets.values.reduce(0) { $0 + $1.bytesPerRow * $1.height }, 3 * 1024 * 1024)
        var last = [WandIvyVisitor]()
        for _ in 0..<40 {
            let visit = WandIvyVisitor.encounter(after: last)
            XCTAssertEqual(visit.count, 3)
            XCTAssertEqual(Set(visit).count, 3)
            XCTAssertTrue(visit.contains(.treeSnake))
            XCTAssertNotEqual(visit, last)
            last = visit
        }
        let center = WandWheelMetrics.wheelSize / 2
        let rim = WandWheelMetrics.outerRadius + WandWheelMetrics.gap / 2
        for visitor in WandIvyVisitor.allCases {
            let journey = visitor.journey(from: .pi * 0.9, clockwise: true, start: 12)
            let tracks = try XCTUnwrap(journey.animations as? [CAKeyframeAnimation])
            let travel = try XCTUnwrap(tracks.first { $0.keyPath == "position" })
            let path = try XCTUnwrap(travel.values as? [NSValue]).map(\.pointValue)
            XCTAssertGreaterThan(path.count, 100)
            XCTAssertTrue(path.allSatisfy { abs(hypot($0.x - center, $0.y - center) - rim) <= 10.01 })
            let poses = tracks.first { $0.keyPath == "contentsRect" }
            if visitor == .ladybird { XCTAssertNil(poses); continue }
            let sheet = try XCTUnwrap(sheets[visitor])
            let frames = try XCTUnwrap(poses?.values as? [NSValue]).map(\.rectValue)
            XCTAssertEqual(poses?.calculationMode, .discrete)
            XCTAssertEqual(frames.count, path.count)
            XCTAssertGreaterThan(Set(frames.map(\.minX)).count, 7)
            for frame in frames {
                XCTAssertGreaterThanOrEqual(frame.minX, 0)
                XCTAssertLessThanOrEqual(frame.maxX, 1.00001)
                XCTAssertEqual(frame.width * CGFloat(sheet.width), visitor.size.width * 2, accuracy: 0.01)
            }
            XCTAssertEqual(journey.beginTime, 12)
            XCTAssertGreaterThan(journey.duration, travel.duration, "Let each animal rest between visits")
        }
    }

    @MainActor private func moving(_ layer: CALayer) -> Int {
        (layer.animationKeys()?.count ?? 0) + (layer.sublayers ?? []).reduce(0) { $0 + moving($1) }
    }

    @MainActor private func landed(_ picture: CALayer) async throws {
        for _ in 0..<500 where picture.contents == nil { try await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertNotNil(picture.contents)
    }

    @MainActor func testLeavesRestWheneverTheWheelStops() async throws {
        let art = try makeArt(photos: false)
        let count = try XCTUnwrap(art.growth(count: 12)).loose.count
        let view = WandIvyView(art: art, count: 12)
        let picture = try XCTUnwrap(view.garden.sublayers?.first)
        view.setMotion(true)
        try await landed(picture)
        let blades = try XCTUnwrap(picture.sublayers)
        XCTAssertEqual(blades.count, count)
        XCTAssertEqual(moving(view.garden), 0, "No window, so nothing may run")

        view.start()
        XCTAssertEqual(moving(view.garden), count + 3)
        let begun = blades.compactMap { $0.animation(forKey: "breeze")?.beginTime }
        XCTAssertEqual(Set(begun).count, 1, "One breeze crosses the whole wheel")
        view.start()
        view.setMotion(true)
        XCTAssertEqual(blades.compactMap { $0.animation(forKey: "breeze")?.beginTime }, begun)

        view.stop()
        XCTAssertEqual(moving(view.garden), 0)
        view.start()
        XCTAssertEqual(moving(view.garden), count + 3)
        view.setMotion(false)
        XCTAssertEqual(moving(view.garden), 0)
        XCTAssertTrue(blades.allSatisfy { CATransform3DIsIdentity($0.transform) })
    }

    @MainActor func testLateCanopyCannotRestartAStoppedWheel() async throws {
        let art = try makeArt(photos: false)
        XCTAssertNotNil(art.growth(count: 12))

        // Stopped before its leaves arrive. They land, and stay at rest.
        let stopped = WandIvyView(art: art, count: 12)
        let picture = try XCTUnwrap(stopped.garden.sublayers?.first)
        stopped.setMotion(true)
        stopped.start()
        stopped.stop()
        try await landed(picture)
        XCTAssertEqual(moving(stopped.garden), 0)

        // Started before they arrive. They join the breeze as they land.
        let early = WandIvyView(art: art, count: 12)
        let canopy = try XCTUnwrap(early.garden.sublayers?.first)
        // AppKit discards animations on a view outside a window at the
        // next run-loop commit. Give it a real offscreen animation context
        // across the asynchronous arrival without opening a panel.
        let gpu = try XCTUnwrap(MTLCreateSystemDefaultDevice())
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: 32, height: 32, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        let texture = try XCTUnwrap(gpu.makeTexture(descriptor: descriptor))
        let renderer = CARenderer(mtlTexture: texture, options: nil)
        let stage = CALayer()
        stage.frame = early.garden.bounds
        renderer.bounds = stage.frame
        renderer.layer = stage
        early.garden.removeFromSuperlayer()
        stage.addSublayer(early.garden)
        defer { renderer.layer = nil }
        early.setMotion(true)
        early.start()
        XCTAssertEqual(moving(early.garden), 3)
        try await landed(canopy)
        XCTAssertGreaterThan(moving(early.garden), 3)
        early.stop()

        // Torn down before they arrive. Nothing lands, and nothing can start it.
        let gone = WandIvyView(art: art, count: 12)
        let empty = try XCTUnwrap(gone.garden.sublayers?.first)
        gone.setMotion(true)
        gone.start()
        WandHUDIvy.dismantleNSView(gone, coordinator: ())
        try await Task.sleep(nanoseconds: 200_000_000)
        gone.start()
        XCTAssertNil(empty.contents)
        XCTAssertNil(empty.sublayers)
        XCTAssertEqual(moving(gone.garden), 0)
    }
}
