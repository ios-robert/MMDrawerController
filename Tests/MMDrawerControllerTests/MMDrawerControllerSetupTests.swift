import XCTest
@testable import MMDrawerController

final class MMDrawerControllerSetupTests: XCTestCase {
    func testDefaultValuesMatchObjectiveC() {
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        assertDefaults(d)
        XCTAssertEqual(d.maximumRightDrawerWidth, 0, "No right drawer means a width of 0")
    }

    func testChildrenAreContainedAfterLoad() {
        let center = LifecycleSpyViewController()
        let left = LifecycleSpyViewController()
        let d = MMDrawerController(center: center, leftDrawerViewController: left)!
        d.loadViewIfNeeded()
        XCTAssertTrue(d.children.contains(center))
        XCTAssertTrue(d.children.contains(left))
        XCTAssertTrue(center.view.superview === d.centerContainerView)
        XCTAssertTrue(left.view.superview === d.childControllerContainerView)
        XCTAssertTrue(left.view.isHidden)
    }

    func testCenterReceivesAppearanceOnce() {
        let center = LifecycleSpyViewController()
        let d = MMDrawerController(center: center, leftDrawerViewController: UIViewController())!
        HostWindow.show(d)
        XCTAssertEqual(center.events, ["willMove(parent)", "didMove(parent)", "willAppear", "didAppear"])
    }

    func testReplacingLeftDrawerWhileOpenSwapsChild() {
        let oldLeft = LifecycleSpyViewController()
        let newLeft = LifecycleSpyViewController()
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: oldLeft)!
        let window = HostWindow.show(d)
        var done = false
        d.open(.left, animated: false) { _ in done = true }
        waitUntil { done }

        d.leftDrawerViewController = newLeft

        XCTAssertNil(oldLeft.parent)
        XCTAssertTrue(newLeft.parent === d)
        XCTAssertEqual(d.openSide, .left)
        XCTAssertTrue(newLeft.view.superview === d.childControllerContainerView)
        XCTAssertFalse(newLeft.view.isHidden)
        XCTAssertEqual(newLeft.appearanceEvents, ["willAppear", "didAppear"])
        XCTAssertEqual(Array(oldLeft.appearanceEvents.suffix(2)), ["willDisappear", "didDisappear"])
        _ = window
    }

    func testStoryboardSubclassInitWithCoder() throws {
        let storyboard = UIStoryboard(name: "StoryboardDrawer", bundle: .module)
        let d = try XCTUnwrap(storyboard.instantiateInitialViewController() as? StoryboardDrawerController)
        assertDefaults(d)
    }

    func testObjectiveCRuntimeName() {
        XCTAssertEqual(NSStringFromClass(MMDrawerController.self), "MMDrawerController")
    }

    private func assertDefaults(_ d: MMDrawerController, file: StaticString = #filePath, line: UInt = #line) {
        if d.leftDrawerViewController != nil { XCTAssertEqual(d.maximumLeftDrawerWidth, 280, file: file, line: line) }
        XCTAssertEqual(d.animationVelocity, 840, file: file, line: line)
        XCTAssertTrue(d.shouldStretchDrawer, file: file, line: line)
        XCTAssertEqual(d.openSide, .none, file: file, line: line)
        XCTAssertEqual(d.openDrawerGestureModeMask, [], file: file, line: line)
        XCTAssertEqual(d.closeDrawerGestureModeMask, [], file: file, line: line)
        XCTAssertEqual(d.centerHiddenInteractionMode, .navigationBarOnly, file: file, line: line)
        XCTAssertTrue(d.showsShadow, file: file, line: line)
        XCTAssertEqual(d.shadowRadius, 10, file: file, line: line)
        XCTAssertEqual(d.shadowOpacity, 0.8, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(d.shadowOffset, CGSize(width: 0, height: -3), file: file, line: line)
        XCTAssertEqual(d.shadowColor, .black, file: file, line: line)
        XCTAssertFalse(d.showsStatusBarBackgroundView, file: file, line: line)
        XCTAssertEqual(d.statusBarViewBackgroundColor, .black, file: file, line: line)
        XCTAssertEqual(d.bezelPanningCenterViewRange, 20, file: file, line: line)
        XCTAssertEqual(d.panVelocityXAnimationThreshold, 200, file: file, line: line)
    }
}

final class CategoryTests: XCTestCase {
    func testDrawerControllerLookup() {
        let center = UIViewController()
        let root = UIViewController()
        let nav = UINavigationController(rootViewController: root)
        let left = UIViewController()
        let d = MMDrawerController(center: nav, leftDrawerViewController: left, rightDrawerViewController: center)!
        XCTAssertTrue(nav.mm_drawerController === d)
        XCTAssertTrue(root.mm_drawerController === d)
        XCTAssertTrue(left.mm_drawerController === d)
        XCTAssertTrue(center.mm_drawerController === d)
        XCTAssertNil(UIViewController().mm_drawerController)
    }

    func testVisibleDrawerFrame() {
        let left = UIViewController()
        let rightRoot = UIViewController()
        let right = UINavigationController(rootViewController: rightRoot)
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: left, rightDrawerViewController: right)!
        HostWindow.show(d)
        XCTAssertEqual(left.mm_visibleDrawerFrame, CGRect(x: 0, y: 0, width: 280, height: 844))
        XCTAssertEqual(rightRoot.mm_visibleDrawerFrame, CGRect(x: 110, y: 0, width: 280, height: 844))
        XCTAssertTrue(UIViewController().mm_visibleDrawerFrame.isNull)
        XCTAssertTrue(d.centerViewController.mm_visibleDrawerFrame.isNull)
    }
}
