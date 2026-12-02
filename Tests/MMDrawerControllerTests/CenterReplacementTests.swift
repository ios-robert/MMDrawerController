import XCTest
@testable import MMDrawerController

final class CenterReplacementTests: XCTestCase {
    private var window: UIWindow?
    private var oldCenter: LifecycleSpyViewController!
    private var newCenter: LifecycleSpyViewController!
    private var drawer: MMDrawerController!

    override func setUp() {
        super.setUp()
        oldCenter = LifecycleSpyViewController()
        newCenter = LifecycleSpyViewController()
        drawer = MMDrawerController(center: oldCenter, leftDrawerViewController: UIViewController(), rightDrawerViewController: UIViewController())
        window = HostWindow.show(drawer)
        oldCenter.clearEvents()
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    private func run(_ action: (@escaping (Bool) -> Void) -> Void) -> Bool? {
        var result: Bool?
        action { result = $0 }
        waitUntil { result != nil }
        return result
    }

    func testReplaceCenterNotAnimatedOrder() {
        XCTAssertEqual(run { drawer.setCenterView(newCenter, withCloseAnimation: false, completion: $0) }, true)
        // The old center leaves its parent after the end of its appearance transition.
        XCTAssertEqual(oldCenter.events, ["willMove(nil)", "willDisappear", "didDisappear", "didMove(nil)"])
        XCTAssertEqual(newCenter.events, ["willMove(parent)", "willAppear", "didAppear", "didMove(parent)"])
        XCTAssertTrue(drawer.centerViewController === newCenter)
    }

    func testReplaceCenterWithCloseAnimationClosesDrawer() {
        _ = run { drawer.open(.left, animated: false, completion: $0) }
        oldCenter.clearEvents()
        XCTAssertEqual(run { drawer.setCenterView(newCenter, withCloseAnimation: true, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertTrue(drawer.centerViewController === newCenter)
        XCTAssertNil(oldCenter.parent)
        XCTAssertEqual(newCenter.appearanceEvents, ["willAppear", "didAppear"])
        XCTAssertEqual(oldCenter.appearanceEvents, ["willDisappear", "didDisappear"])
    }

    func testReplaceCenterWithFullCloseAnimationOvershoots() {
        _ = run { drawer.open(.left, animated: false, completion: $0) }
        var finished: Bool?
        drawer.setCenterView(newCenter, withFullCloseAnimation: true) { finished = $0 }
        XCTAssertGreaterThan(drawer.visibleLeftDrawerWidth, drawer.maximumLeftDrawerWidth)
        waitUntil { finished != nil }
        XCTAssertEqual(finished, true)
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertTrue(drawer.centerViewController === newCenter)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 0)
    }

    func testSettingSameCenterDoesNothing() {
        drawer.centerViewController = oldCenter
        XCTAssertEqual(oldCenter.events, [])
    }

    // Review Focus 4
    func testNilCompletionsAreAccepted() {
        drawer.setCenterView(newCenter, withCloseAnimation: true, completion: nil)
        drawer.setCenterView(oldCenter, withFullCloseAnimation: true, completion: nil)
        drawer.setMaximumLeftDrawerWidth(200, animated: true, completion: nil)
        drawer.setMaximumRightDrawerWidth(200, animated: false, completion: nil)
        drawer.bouncePreview(for: .left, completion: nil)
        waitUntil(timeout: 1.5) { false }
        XCTAssertTrue(drawer.centerViewController === oldCenter)
    }
}

final class DrawerWidthAndBounceTests: XCTestCase {
    private var window: UIWindow?
    private var drawer: MMDrawerController!

    override func setUp() {
        super.setUp()
        drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())
        window = HostWindow.show(drawer)
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    func testWidthChangeWhileOpenMovesCenter() {
        drawer.open(.left, animated: false, completion: nil)
        waitUntil { drawer.openSide == .left }
        var done = false
        drawer.setMaximumLeftDrawerWidth(200, animated: false) { _ in done = true }
        waitUntil { done }
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, 200)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 200)
        XCTAssertEqual(drawer.leftDrawerViewController.view.frame.width, 200)
    }

    func testWidthChangeWhileClosedKeepsCenter() {
        drawer.maximumLeftDrawerWidth = 200
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, 200)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 0)
    }

    func testBouncePreview() {
        var finished: Bool?
        drawer.bouncePreview(for: .left) { finished = $0 }
        let animation = drawer.centerContainerView!.layer.animation(forKey: "bouncing") as? CAKeyframeAnimation
        XCTAssertEqual(animation?.values?.count, 32)
        XCTAssertEqual(animation?.keyPath, "position.x")
        waitUntil(timeout: 3) { finished != nil }
        XCTAssertEqual(finished, true)
        XCTAssertEqual(drawer.openSide, .none)
    }

    func testBouncePreviewWithoutDrawerCompletesFalse() {
        var finished: Bool?
        drawer.bouncePreview(for: .right, distance: 30) { finished = $0 }
        XCTAssertEqual(finished, false)
    }
}
