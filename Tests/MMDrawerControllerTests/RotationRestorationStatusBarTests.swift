import XCTest
@testable import MMDrawerController

private final class RotationSpyDrawerController: MMDrawerController {
    var log: [String] = []
    weak var coordinator: FakeTransitionCoordinator?

    override func prepareDrawerForSizeTransition(to size: CGSize) {
        super.prepareDrawerForSizeTransition(to: size)
        log.append("prepare")
    }

    override func animateDrawerAlongsideSizeTransition(to size: CGSize) {
        super.animateDrawerAlongsideSizeTransition(to: size)
        log.append(coordinator?.log.last == "animateBegin" ? "animate(inside)" : "animate(outside)")
    }
}

final class RotationTests: XCTestCase {
    func testSizeTransitionCallsHooksInOrder() {
        let d = RotationSpyDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        let coordinator = FakeTransitionCoordinator()
        d.coordinator = coordinator
        d.viewWillTransition(to: CGSize(width: 844, height: 390), with: coordinator)
        XCTAssertEqual(d.log, ["prepare", "animate(inside)"])
        _ = window
    }

    func testShadowPathFollowsNewSize() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        d.open(.left, animated: false, completion: nil)
        waitUntil { d.openSide == .left }
        let container = d.centerContainerView!
        XCTAssertEqual(container.layer.shadowPath?.boundingBox, container.bounds)

        let newSize = CGSize(width: 844, height: 390)
        window.frame = CGRect(origin: .zero, size: newSize)
        window.layoutIfNeeded()
        d.viewWillTransition(to: newSize, with: FakeTransitionCoordinator())

        XCTAssertEqual(container.layer.shadowPath?.boundingBox, container.bounds)
        XCTAssertNotNil(container.layer.animation(forKey: "transition"))
    }

    func testPrepareResetsGestureInProgress() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        d.setDrawerVisualStateBlock { _, _, _ in }
        d.open(.left, animated: false, completion: nil)
        waitUntil { d.openSide == .left }
        d.leftDrawerViewController.view.layer.transform = CATransform3DMakeScale(0.5, 0.5, 1)
        d.prepareDrawerForSizeTransition(to: CGSize(width: 844, height: 390))
        // No gesture is in the changed state, so the visual state is left as it is .
        XCTAssertEqual(d.leftDrawerViewController.view.layer.transform.m11, 0.5, accuracy: 0.0001)
        _ = window
    }
}

final class StateRestorationTests: XCTestCase {
    func testEncodeStoresOpenSideAndChildren() throws {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        d.open(.left, animated: false, completion: nil)
        waitUntil { d.openSide == .left }

        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        d.encodeRestorableState(with: archiver)
        archiver.finishEncoding()

        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeInteger(forKey: "MMDrawerOpenSide"), MMDrawerSide.left.rawValue)
        XCTAssertTrue(unarchiver.containsValue(forKey: "MMDrawerLeftDrawer"))
        XCTAssertTrue(unarchiver.containsValue(forKey: "MMDrawerCenter"))
        XCTAssertFalse(unarchiver.containsValue(forKey: "MMDrawerRightDrawer"))
        _ = window
    }

    func testDecodeReopensSide() throws {
        let d = MMDrawerController(center: UIViewController(), rightDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)

        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode(MMDrawerSide.right.rawValue, forKey: "MMDrawerOpenSide")
        archiver.finishEncoding()
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
        unarchiver.requiresSecureCoding = false

        d.decodeRestorableState(with: unarchiver)
        waitUntil { d.openSide == .right }
        XCTAssertEqual(d.openSide, .right)
        _ = window
    }
}

final class StatusBarViewTests: XCTestCase {
    func testStatusBarBackgroundShiftsContainer() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let window = HostWindow.show(d)
        d.statusBarViewBackgroundColor = .red
        d.showsStatusBarBackgroundView = true
        let statusBarHeight = d.statusBarBackgroundHeight

        XCTAssertEqual(d.childControllerContainerView.frame.minY, statusBarHeight)
        XCTAssertEqual(d.childControllerContainerView.frame.height, d.view.bounds.height - statusBarHeight)
        XCTAssertEqual(d.dummyStatusBarView.frame.height, statusBarHeight)
        XCTAssertFalse(d.dummyStatusBarView.isHidden)
        XCTAssertEqual(d.dummyStatusBarView.backgroundColor, .red)

        d.showsStatusBarBackgroundView = false
        XCTAssertEqual(d.childControllerContainerView.frame.minY, 0)
        XCTAssertTrue(d.dummyStatusBarView.isHidden)
        _ = window
    }

    func testVisibleDrawerFrameAccountsForStatusBar() {
        let left = UIViewController()
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: left)!
        let window = HostWindow.show(d)
        d.showsStatusBarBackgroundView = true
        // Only the height is shortened; the origin stays at 0.
        XCTAssertEqual(left.mm_visibleDrawerFrame,
                       CGRect(x: 0, y: 0, width: 280, height: HostWindow.defaultSize.height - d.statusBarBackgroundHeight))
        _ = window
    }

    func testStatusBarChildFollowsOpenSide() {
        let left = UIViewController()
        let center = UIViewController()
        let d = MMDrawerController(center: center, leftDrawerViewController: left)!
        let window = HostWindow.show(d)
        XCTAssertTrue(d.childForStatusBarStyle === center)
        d.open(.left, animated: false, completion: nil)
        waitUntil { d.openSide == .left }
        XCTAssertTrue(d.childForStatusBarStyle === left)
        XCTAssertTrue(d.childForStatusBarHidden === left)
        _ = window
    }
}
