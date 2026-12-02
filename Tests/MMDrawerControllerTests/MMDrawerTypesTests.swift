import XCTest
@testable import MMDrawerController

final class MMDrawerTypesTests: XCTestCase {
    func testDrawerSideRawValues() {
        XCTAssertEqual([MMDrawerSide.none, .left, .right].map(\.rawValue), [0, 1, 2])
    }

    func testOpenGestureModeBits() {
        XCTAssertEqual(MMOpenDrawerGestureMode.panningNavigationBar.rawValue, 1 << 1)
        XCTAssertEqual(MMOpenDrawerGestureMode.panningCenterView.rawValue, 1 << 2)
        XCTAssertEqual(MMOpenDrawerGestureMode.bezelPanningCenterView.rawValue, 1 << 3)
        XCTAssertEqual(MMOpenDrawerGestureMode.custom.rawValue, 1 << 4)
        XCTAssertEqual(MMOpenDrawerGestureMode.all.rawValue, (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4))
    }

    func testCloseGestureModeBits() {
        XCTAssertEqual(MMCloseDrawerGestureMode.tapNavigationBar.rawValue, 1 << 4)
        XCTAssertEqual(MMCloseDrawerGestureMode.tapCenterView.rawValue, 1 << 5)
        XCTAssertEqual(MMCloseDrawerGestureMode.panningDrawerView.rawValue, 1 << 6)
        XCTAssertEqual(MMCloseDrawerGestureMode.custom.rawValue, 1 << 7)
        XCTAssertEqual(MMCloseDrawerGestureMode.all.rawValue, 0b1111_1110)
    }

    func testInteractionModeRawValues() {
        XCTAssertEqual([MMDrawerOpenCenterInteractionMode.none, .full, .navigationBarOnly].map(\.rawValue), [0, 1, 2])
    }
}
