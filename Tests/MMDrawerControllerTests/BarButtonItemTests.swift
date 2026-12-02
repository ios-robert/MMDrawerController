import XCTest
@testable import MMDrawerController

/// The item shows a drawn 26x26 hamburger image (plain style, no custom view).
final class BarButtonItemTests: XCTestCase {
    private enum Icon {
        static let side: CGFloat = 26
        static let probeX = 13
        static let barRows = [6, 12, 18]
        static let gapRow = 9
        static let barLeftEdge = 5
        static let barRightEdge = 20
    }

    final class Target: NSObject {
        var tapCount = 0
        @objc func tap(_ sender: Any?) { tapCount += 1 }
    }

    func testInitStoresTargetAndAction() {
        let target = Target()
        let item = MMDrawerBarButtonItem(target: target, action: #selector(Target.tap(_:)))!
        XCTAssertTrue(item.target === target)
        XCTAssertEqual(item.action, #selector(Target.tap(_:)))
    }

    func testUsesPlainImageWithoutCustomView() {
        let item = MMDrawerBarButtonItem(target: nil, action: nil)!
        XCTAssertNil(item.customView)
        XCTAssertEqual(item.style, .plain)
        XCTAssertEqual(item.image?.size, CGSize(width: Icon.side, height: Icon.side))
    }

    func testImageIsSharedBetweenItems() {
        let first = MMDrawerBarButtonItem(target: nil, action: nil)!
        let second = MMDrawerBarButtonItem(target: nil, action: nil)!
        XCTAssertTrue(first.image === second.image)
    }

    func testImageDrawsThreeBars() throws {
        let image = try XCTUnwrap(MMDrawerBarButtonItem(target: nil, action: nil)!.image)
        let alpha = try alphaMap(of: image)
        for row in Icon.barRows {
            XCTAssertGreaterThan(alpha(Icon.probeX, row), 0, "Bar expected at row \(row)")
            XCTAssertGreaterThan(alpha(Icon.barLeftEdge, row), 0)
            XCTAssertGreaterThan(alpha(Icon.barRightEdge, row), 0)
            XCTAssertEqual(alpha(Icon.barLeftEdge - 1, row), 0)
            XCTAssertEqual(alpha(Icon.barRightEdge + 1, row), 0)
        }
        XCTAssertEqual(alpha(Icon.probeX, Icon.gapRow), 0)
    }

    func testTintColorIsKept() {
        let item = MMDrawerBarButtonItem(target: nil, action: nil)!
        item.tintColor = .red
        XCTAssertEqual(item.tintColor, .red)
    }

    @available(*, deprecated)
    func testDeprecatedColorMethodsHaveNoEffect() {
        let item = MMDrawerBarButtonItem(target: nil, action: nil)!
        item.setMenuButtonColor(.green, for: .normal)
        item.setShadowColor(.green, for: .normal)
        XCTAssertNil(item.menuButtonColor(for: .normal))
        XCTAssertNil(item.shadowColor(for: .highlighted))
    }

    func testDecodedItemRebuildsImage() throws {
        let original = MMDrawerBarButtonItem(target: nil, action: #selector(Target.tap(_:)))!
        let data = try NSKeyedArchiver.archivedData(withRootObject: original, requiringSecureCoding: false)
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        let decoded = try XCTUnwrap(unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? MMDrawerBarButtonItem)
        XCTAssertEqual(decoded.action, #selector(Target.tap(_:)))
        XCTAssertNil(decoded.customView)
        XCTAssertEqual(decoded.image?.size, CGSize(width: Icon.side, height: Icon.side))
    }

    func testInheritedConvenienceInitializerStillWorks() {
        let item = MMDrawerBarButtonItem(title: "Menu", style: .plain, target: nil, action: nil)
        XCTAssertEqual(item.title, "Menu")
    }

    func testObjectiveCRuntimeNames() {
        XCTAssertEqual(NSStringFromClass(MMDrawerBarButtonItem.self), "MMDrawerBarButtonItem")
        XCTAssertEqual(NSStringFromClass(MMDrawerController.self), "MMDrawerController")
        XCTAssertEqual(NSStringFromClass(MMDrawerVisualState.self), "MMDrawerVisualState")
    }

    /// Renders the image at 1x and returns a lookup of the alpha value per point.
    private func alphaMap(of image: UIImage) throws -> (Int, Int) -> UInt8 {
        let width = Int(Icon.side)
        let height = Int(Icon.side)
        var pixels = [UInt8](repeating: 0, count: width * height)
        let context = try XCTUnwrap(CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8,
                                              bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                                              bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
        UIGraphicsPushContext(context)
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        image.draw(in: CGRect(x: 0, y: 0, width: width, height: height))
        UIGraphicsPopContext()
        let snapshot = pixels
        return { x, y in snapshot[y * width + x] }
    }
}
