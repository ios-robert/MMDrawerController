import XCTest
@testable import MMDrawerController

final class OpenCloseTests: XCTestCase {
    private var window: UIWindow?
    private var left: LifecycleSpyViewController!
    private var right: LifecycleSpyViewController!
    private var drawer: MMDrawerController!

    override func setUp() {
        super.setUp()
        left = LifecycleSpyViewController()
        right = LifecycleSpyViewController()
        drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: left, rightDrawerViewController: right)
        window = HostWindow.show(drawer)
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    private var centerMinX: CGFloat { drawer.centerContainerView!.frame.minX }

    private func run(_ action: (@escaping (Bool) -> Void) -> Void) -> Bool? {
        var result: Bool?
        action { result = $0 }
        waitUntil { result != nil }
        return result
    }

    func testOpenLeftNotAnimated() {
        XCTAssertEqual(run { drawer.open(.left, animated: false, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertEqual(centerMinX, 280)
        XCTAssertEqual(drawer.visibleLeftDrawerWidth, 280)
        XCTAssertEqual(drawer.visibleRightDrawerWidth, 0)
    }

    func testOpenRightNotAnimated() {
        XCTAssertEqual(run { drawer.open(.right, animated: false, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .right)
        XCTAssertEqual(centerMinX, -280)
        XCTAssertEqual(drawer.visibleRightDrawerWidth, 280)
    }

    func testCloseNotAnimated() {
        _ = run { drawer.open(.left, animated: false, completion: $0) }
        XCTAssertEqual(run { drawer.closeDrawer(animated: false, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertEqual(centerMinX, 0)
        XCTAssertTrue(left.view.isHidden)
    }

    func testToggleLeftTwice() {
        _ = run { drawer.toggle(.left, animated: false, completion: $0) }
        XCTAssertEqual(drawer.openSide, .left)
        _ = run { drawer.toggle(.left, animated: false, completion: $0) }
        XCTAssertEqual(drawer.openSide, .none)
    }

    func testToggleLeftWhileRightOpenDoesNothing() {
        _ = run { drawer.open(.right, animated: false, completion: $0) }
        XCTAssertEqual(run { drawer.toggle(.left, animated: false, completion: $0) }, false)
        XCTAssertEqual(drawer.openSide, .right)
    }

    func testOpenAnimatedCompletes() {
        XCTAssertEqual(run { drawer.open(.left, animated: true, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertFalse(drawer.isAnimatingDrawer)
        XCTAssertTrue(drawer.view.isUserInteractionEnabled)
    }

    func testAsyncVariants() async {
        let opened = await drawer.open(.left, animated: true)
        XCTAssertTrue(opened)
        XCTAssertEqual(drawer.openSide, .left)
        let closed = await drawer.closeDrawer(animated: true)
        XCTAssertTrue(closed)
        let toggled = await drawer.toggle(.right, animated: false)
        XCTAssertTrue(toggled)
        XCTAssertEqual(drawer.openSide, .right)
    }

    func testAnimationDurationHasMinimum() {
        XCTAssertEqual(drawer.animationDuration(forAnimationDistance: 1), 0.15, accuracy: 0.0001)
        XCTAssertEqual(drawer.animationDuration(forAnimationDistance: 840), 1.0, accuracy: 0.0001)
    }

    func testVisualStateBlockReceivesFullPercent() {
        var last: (MMDrawerSide, CGFloat)?
        drawer.setDrawerVisualStateBlock { controller, side, percent in
            XCTAssertNotNil(controller)
            last = (side, percent)
        }
        _ = run { drawer.open(.left, animated: false, completion: $0) }
        XCTAssertEqual(last?.0, .left)
        XCTAssertEqual(last?.1, 1.0)
    }

    // Review Focus 1
    func testOpenSideWithoutDrawerControllerCompletesFalse() {
        drawer.rightDrawerViewController = nil
        XCTAssertEqual(run { drawer.open(.right, animated: true, completion: $0) }, false)
        XCTAssertEqual(drawer.openSide, .none)
        XCTAssertFalse(drawer.isAnimatingDrawer)
        XCTAssertTrue(drawer.view.isUserInteractionEnabled)
        XCTAssertEqual(run { drawer.open(.right, animated: false, completion: $0) }, false)
    }

    // Review Focus 2
    func testSecondOpenWhileAnimatingCompletesFalse() {
        var first: Bool?
        var second: Bool?
        drawer.open(.left, animated: true) { first = $0 }
        drawer.open(.left, animated: true) { second = $0 }
        XCTAssertEqual(second, false)
        waitUntil { first != nil }
        XCTAssertEqual(first, true)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertEqual(centerMinX, 280)
    }

    // Review Focus 4
    func testNilCompletionsAreAccepted() {
        drawer.open(.left, animated: false, completion: nil)
        waitUntil { drawer.openSide == .left }
        drawer.closeDrawer(animated: true, completion: nil)
        waitUntil { drawer.openSide == .none && !drawer.isAnimatingDrawer }
        drawer.toggle(.right, animated: true, completion: nil)
        waitUntil { drawer.openSide == .right && !drawer.isAnimatingDrawer }
        drawer.toggle(.right, animated: false, completion: nil)
        waitUntil { drawer.openSide == .none }
        XCTAssertEqual(drawer.openSide, .none)
    }

    func testDrawerAppearanceOnOpenAndClose() {
        left.clearEvents()
        _ = run { drawer.open(.left, animated: false, completion: $0) }
        XCTAssertEqual(left.appearanceEvents, ["willAppear", "didAppear"])
        _ = run { drawer.closeDrawer(animated: false, completion: $0) }
        XCTAssertEqual(left.appearanceEvents, ["willAppear", "didAppear", "willDisappear", "didDisappear"])
    }

    func testSubclassVariantsWithVelocity() {
        XCTAssertEqual(run { drawer.open(.left, animated: true, velocity: 2000, animationOptions: .curveEaseOut, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .left)
        XCTAssertEqual(run { drawer.closeDrawer(animated: true, velocity: 2000, animationOptions: .curveEaseOut, completion: $0) }, true)
        XCTAssertEqual(drawer.openSide, .none)
    }
}

final class StoryboardScenarioTests: XCTestCase {
    // Review Focus 5
    func testStoryboardSubclassOpensLeftInViewDidLoad() throws {
        let storyboard = UIStoryboard(name: "StoryboardDrawer", bundle: .module)
        let d = try XCTUnwrap(storyboard.instantiateInitialViewController() as? StoryboardDrawerController)
        let window = HostWindow.show(d)
        waitUntil { d.openSide == .left }

        XCTAssertEqual(d.openSide, .left)
        XCTAssertGreaterThan(d.widthInViewDidLoad, 0)
        XCTAssertEqual(d.maximumLeftDrawerWidth, d.widthInViewDidLoad)
        XCTAssertEqual(d.centerContainerView!.frame.minX, d.maximumLeftDrawerWidth)
        XCTAssertEqual(d.animationVelocity, d.widthInViewDidLoad * 3)
        XCTAssertFalse(d.showsShadow)
        XCTAssertFalse(d.leftSpy.view.isHidden)
        XCTAssertEqual(d.leftSpy.appearanceEvents, ["willAppear", "didAppear"])
        XCTAssertEqual(d.centerSpy.appearanceEvents, ["willAppear", "didAppear"])
        XCTAssertTrue(d.centerSpy.mm_drawerController === d)
        _ = window
    }
}
