import XCTest
@testable import MMDrawerController

final class GestureTests: XCTestCase {
    private var window: UIWindow?
    private var drawer: MMDrawerController!
    /// A point inside the center content, below the navigation bar.
    private let contentY: CGFloat = 400

    override func setUp() {
        super.setUp()
        let center = UINavigationController(rootViewController: UIViewController())
        drawer = MMDrawerController(center: center, leftDrawerViewController: UIViewController(), rightDrawerViewController: UIViewController())
        window = HostWindow.show(drawer)
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    private func openLeft() {
        drawer.open(.left, animated: false, completion: nil)
        waitUntil { drawer.openSide == .left }
    }

    private func pan(_ translation: CGFloat, velocity: CGFloat) -> StubPanGestureRecognizer {
        let pan = StubPanGestureRecognizer()
        pan.stubState = .began
        drawer.panGestureCallback(pan)
        pan.stubState = .changed
        pan.stubTranslation = CGPoint(x: translation, y: 0)
        drawer.panGestureCallback(pan)
        pan.stubState = .ended
        pan.stubVelocity = CGPoint(x: velocity, y: 0)
        drawer.panGestureCallback(pan)
        waitUntil { !drawer.isAnimatingDrawer }
        return pan
    }

    func testShouldReceiveRespectsOpenMask() {
        let pan = UIPanGestureRecognizer()
        XCTAssertFalse(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 10, y: contentY))))
        drawer.openDrawerGestureModeMask = .bezelPanningCenterView
        XCTAssertTrue(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 10, y: contentY))))
        XCTAssertFalse(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 100, y: contentY))))
        XCTAssertTrue(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 380, y: contentY))))
        drawer.openDrawerGestureModeMask = .panningCenterView
        XCTAssertTrue(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 100, y: contentY))))
    }

    func testBezelRangeUsesProperty() {
        let pan = UIPanGestureRecognizer()
        drawer.openDrawerGestureModeMask = .bezelPanningCenterView
        XCTAssertFalse(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 30, y: contentY))))
        drawer.bezelPanningCenterViewRange = 40
        XCTAssertTrue(drawer.gestureRecognizer(pan, shouldReceive: StubTouch(point: CGPoint(x: 30, y: contentY))))
    }

    func testShouldReceiveTapWhenOpen() {
        openLeft()
        let tap = UITapGestureRecognizer()
        let inCenter = StubTouch(point: CGPoint(x: 300, y: contentY))
        XCTAssertFalse(drawer.gestureRecognizer(tap, shouldReceive: inCenter))
        drawer.closeDrawerGestureModeMask = .tapCenterView
        XCTAssertTrue(drawer.gestureRecognizer(tap, shouldReceive: inCenter))
        XCTAssertFalse(drawer.gestureRecognizer(tap, shouldReceive: StubTouch(point: CGPoint(x: 100, y: contentY))))
        drawer.closeDrawerGestureModeMask = .panningDrawerView
        XCTAssertTrue(drawer.gestureRecognizer(UIPanGestureRecognizer(), shouldReceive: StubTouch(point: CGPoint(x: 100, y: contentY))))
    }

    func testCustomGestureBlockDecides() {
        let pan = UIPanGestureRecognizer()
        let touch = StubTouch(point: CGPoint(x: 100, y: contentY))
        drawer.openDrawerGestureModeMask = .custom
        drawer.setGestureShouldRecognizeTouch { _, _, _ in false }
        XCTAssertFalse(drawer.gestureRecognizer(pan, shouldReceive: touch))
        drawer.setGestureShouldRecognizeTouch { controller, gesture, receivedTouch in
            controller === self.drawer && gesture === pan && receivedTouch === touch
        }
        XCTAssertTrue(drawer.gestureRecognizer(pan, shouldReceive: touch))
    }

    func testPanReleaseAboveVelocityThresholdOpens() {
        _ = pan(60, velocity: 250)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 280)
    }

    func testPanReleaseBelowThresholdBeforeHalfCloses() {
        _ = pan(60, velocity: 150)
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 0)
    }

    func testPanReleasePastHalfOpens() {
        _ = pan(200, velocity: 0)
        XCTAssertEqual(drawer.openSide, .left)
    }

    func testPanToRightDrawer() {
        _ = pan(-200, velocity: 0)
        XCTAssertEqual(drawer.openSide, .right)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, -280)
    }

    func testPanOriginIsFloored() {
        let pan = StubPanGestureRecognizer()
        pan.stubState = .began
        drawer.panGestureCallback(pan)
        pan.stubState = .changed
        pan.stubTranslation = CGPoint(x: 60.7, y: 0)
        drawer.panGestureCallback(pan)
        XCTAssertEqual(drawer.centerContainerView!.frame.minX, 60)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertFalse(drawer.view.isUserInteractionEnabled)
    }

    func testTapClosesOpenDrawer() {
        openLeft()
        var received: UIGestureRecognizer?
        drawer.setGestureCompletionBlock { _, gesture in received = gesture }
        let tap = UITapGestureRecognizer()
        drawer.tapGestureCallback(tap)
        waitUntil { received != nil }
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertTrue(received === tap)
    }

    func testGestureCompletionBlockCalledAfterPan() {
        var received: UIGestureRecognizer?
        drawer.setGestureCompletionBlock { _, gesture in received = gesture }
        let recognizer = pan(200, velocity: 0)
        waitUntil { received != nil }
        XCTAssertTrue(received === recognizer)
        XCTAssertTrue(drawer.view.isUserInteractionEnabled)
    }

    func testCenterInteractionModeBlocksHits() {
        openLeft()
        let container = drawer.centerContainerView!
        let point = CGPoint(x: 10, y: contentY)
        drawer.centerHiddenInteractionMode = .none
        XCTAssertNil(container.hitTest(point, with: nil))
        drawer.centerHiddenInteractionMode = .navigationBarOnly
        XCTAssertNil(container.hitTest(point, with: nil))
        drawer.centerHiddenInteractionMode = .full
        XCTAssertNotNil(container.hitTest(point, with: nil))
    }

    func testGestureRecognizersAreInstalled() {
        let recognizers = drawer.view.gestureRecognizers ?? []
        // The delegate is an internal object that forwards to the drawer controller (see ReviewFixTests).
        XCTAssertTrue(recognizers.contains { $0 is UIPanGestureRecognizer && $0.delegate != nil })
        XCTAssertTrue(recognizers.contains { $0 is UITapGestureRecognizer && $0.delegate != nil })
    }
}

final class StretchTests: XCTestCase {
    /// Re-statement of the overshoot formula, used as the expected value.
    private func expectedOriginX(_ originX: CGFloat, _ target: CGFloat, _ maxOvershoot: CGFloat) -> CGFloat {
        let delta = abs(originX - target)
        let nonLinearRange = maxOvershoot * 0.75
        let scaling = delta - nonLinearRange
        let overshoot = nonLinearRange + scaling * nonLinearRange / sqrt(scaling * scaling + 15000)
        if delta < nonLinearRange { return originX }
        return target < 0 ? target - overshoot.rounded() : target + overshoot.rounded()
    }

    func testOvershootFormula() {
        XCTAssertEqual(MMDrawerController.originX(forDrawerOrigin: 300, targetOriginOffset: 280, maxOvershoot: 28), 300)
        XCTAssertEqual(MMDrawerController.originX(forDrawerOrigin: 340, targetOriginOffset: 280, maxOvershoot: 28), expectedOriginX(340, 280, 28))
        XCTAssertEqual(MMDrawerController.originX(forDrawerOrigin: 340, targetOriginOffset: 280, maxOvershoot: 28), 307)
        XCTAssertEqual(MMDrawerController.originX(forDrawerOrigin: -400, targetOriginOffset: -280, maxOvershoot: 28), expectedOriginX(-400, -280, 28))
    }

    func testStretchStopsAtMaximumWhenDisabled() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        d.shouldStretchDrawer = false
        let pan = StubPanGestureRecognizer()
        pan.stubState = .began
        d.panGestureCallback(pan)
        pan.stubState = .changed
        pan.stubTranslation = CGPoint(x: 400, y: 0)
        d.panGestureCallback(pan)
        XCTAssertEqual(d.centerContainerView!.frame.minX, 280)
        _ = window
    }

    func testStretchOvershootsWhenEnabled() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        let pan = StubPanGestureRecognizer()
        pan.stubState = .began
        d.panGestureCallback(pan)
        pan.stubState = .changed
        pan.stubTranslation = CGPoint(x: 400, y: 0)
        d.panGestureCallback(pan)
        let maxOvershoot = (390 - 280) * 0.1
        XCTAssertEqual(d.centerContainerView!.frame.minX, expectedOriginX(400, 280, maxOvershoot))
        XCTAssertNotEqual(d.leftDrawerViewController.view.layer.transform.m11, 1)
        _ = window
    }
}
