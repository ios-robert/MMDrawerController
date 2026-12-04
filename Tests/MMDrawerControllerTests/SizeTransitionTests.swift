import XCTest
@testable import MMDrawerController

/// Drawer subclass that sizes its drawers from the container size, like an app whose left drawer fills the screen.
private final class ContainerWidthDrawerController: MMDrawerController {
    /// Returns the width for a side and container size. The default fills the container width.
    var widthProvider: (MMDrawerSide, CGSize) -> CGFloat? = { _, size in size.width }

    override func maximumDrawerWidth(for drawerSide: MMDrawerSide, containerSize: CGSize) -> CGFloat? {
        widthProvider(drawerSide, containerSize)
    }
}

/// Size transitions: optional container based drawer widths and frame layout per open side.
final class SizeTransitionTests: XCTestCase {
    private enum Size {
        /// Folded and unfolded window sizes of a foldable phone.
        static let folded = CGSize(width: 466, height: 678)
        static let unfolded = CGSize(width: 669, height: 951)
        static let landscape = CGSize(width: 844, height: 390)
    }

    private var window: UIWindow?

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    /// Shows the drawer, opens `side` (if any) without animation and waits until it is open.
    private func show(_ drawer: MMDrawerController, size: CGSize, open side: MMDrawerSide) {
        window = HostWindow.show(drawer, size: size)
        if side != .none {
            drawer.open(side, animated: false, completion: nil)
            waitUntil { drawer.openSide == side }
        }
    }

    /// Resizes the window like UIKit does, then runs the transition with the alongside block.
    private func transition(_ drawer: MMDrawerController, to size: CGSize, resizeWindow: Bool = true) {
        if resizeWindow, let window {
            window.frame = CGRect(origin: .zero, size: size)
            window.layoutIfNeeded()
        }
        drawer.viewWillTransition(to: size, with: FakeTransitionCoordinator())
    }

    private func makeLeftDrawer(width: CGFloat) -> ContainerWidthDrawerController {
        let drawer = ContainerWidthDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        drawer.maximumLeftDrawerWidth = width
        return drawer
    }

    // MARK: - Default behavior

    func testDefaultImplementationReturnsNil() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        XCTAssertNil(drawer.maximumDrawerWidth(for: .left, containerSize: Size.unfolded))
        XCTAssertNil(drawer.maximumDrawerWidth(for: .right, containerSize: Size.unfolded))
    }

    func testWithoutOverrideTheWidthStaysFixed() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer, size: HostWindow.defaultSize, open: .left)
        let width = drawer.maximumLeftDrawerWidth

        transition(drawer, to: Size.landscape)

        XCTAssertEqual(drawer.maximumLeftDrawerWidth, width)
        XCTAssertEqual(drawer.leftDrawerViewController.view.frame, CGRect(x: 0, y: 0, width: width, height: Size.landscape.height))
        XCTAssertEqual(drawer.centerContainerView?.frame,
                       CGRect(x: width, y: 0, width: Size.landscape.width, height: Size.landscape.height))
    }

    // MARK: - Container based width

    func testLeftWidthFollowsGrowingContainer() {
        let drawer = makeLeftDrawer(width: Size.folded.width)
        show(drawer, size: Size.folded, open: .left)

        transition(drawer, to: Size.unfolded)

        let width = Size.unfolded.width
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, width)
        XCTAssertEqual(drawer.leftDrawerViewController.view.frame, CGRect(origin: .zero, size: Size.unfolded))
        XCTAssertEqual(drawer.centerContainerView?.frame, CGRect(origin: CGPoint(x: width, y: 0), size: Size.unfolded))
    }

    func testLeftWidthFollowsShrinkingContainer() {
        let drawer = makeLeftDrawer(width: Size.unfolded.width)
        show(drawer, size: Size.unfolded, open: .left)

        transition(drawer, to: Size.folded)

        let width = Size.folded.width
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, width)
        XCTAssertEqual(drawer.leftDrawerViewController.view.frame, CGRect(origin: .zero, size: Size.folded))
        XCTAssertEqual(drawer.centerContainerView?.frame, CGRect(origin: CGPoint(x: width, y: 0), size: Size.folded))
    }

    /// The frames come from the transition size, not from the current view bounds.
    func testFramesUseTheTransitionSize() {
        let drawer = makeLeftDrawer(width: Size.folded.width)
        show(drawer, size: Size.folded, open: .left)

        transition(drawer, to: Size.unfolded, resizeWindow: false)

        XCTAssertEqual(drawer.centerContainerView?.frame,
                       CGRect(origin: CGPoint(x: Size.unfolded.width, y: 0), size: Size.unfolded))
    }

    func testRightWidthFollowsContainer() {
        let drawer = ContainerWidthDrawerController(center: UIViewController(), rightDrawerViewController: UIViewController())!
        drawer.widthProvider = { _, size in size.width / 2 }
        show(drawer, size: Size.folded, open: .right)

        transition(drawer, to: Size.unfolded)

        let width = Size.unfolded.width / 2
        XCTAssertEqual(drawer.maximumRightDrawerWidth, width)
        XCTAssertEqual(drawer.rightDrawerViewController.view.frame,
                       CGRect(x: Size.unfolded.width - width, y: 0, width: width, height: Size.unfolded.height))
        XCTAssertEqual(drawer.centerContainerView?.frame, CGRect(origin: CGPoint(x: -width, y: 0), size: Size.unfolded))
    }

    func testClosedDrawerCenterFillsContainer() {
        let drawer = makeLeftDrawer(width: Size.folded.width)
        show(drawer, size: Size.folded, open: .none)

        transition(drawer, to: Size.unfolded)

        XCTAssertEqual(drawer.maximumLeftDrawerWidth, Size.unfolded.width)
        XCTAssertEqual(drawer.centerContainerView?.frame, CGRect(origin: .zero, size: Size.unfolded))
        XCTAssertEqual(drawer.leftDrawerViewController.view.frame.width, Size.unfolded.width)
    }

    func testNilOrNonPositiveWidthKeepsTheCurrentWidth() {
        let drawer = makeLeftDrawer(width: Size.folded.width)
        show(drawer, size: Size.folded, open: .left)

        drawer.widthProvider = { _, _ in nil }
        transition(drawer, to: Size.unfolded)
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, Size.folded.width)

        drawer.widthProvider = { _, _ in 0 }
        transition(drawer, to: Size.folded)
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, Size.folded.width)

        drawer.widthProvider = { _, _ in -1 }
        transition(drawer, to: Size.unfolded)
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, Size.folded.width)
    }

    func testPanInProgressIsCancelledAndTheNewWidthApplies() {
        let drawer = makeLeftDrawer(width: Size.folded.width)
        show(drawer, size: Size.folded, open: .left)
        drawer.setDrawerVisualStateBlock { _, _, _ in }
        let pan = StubPanGestureRecognizer()
        pan.stubState = .changed
        drawer.view.addGestureRecognizer(pan)
        drawer.leftDrawerViewController.view.layer.transform = CATransform3DMakeScale(0.5, 0.5, 1)

        transition(drawer, to: Size.unfolded)

        XCTAssertTrue(CATransform3DIsIdentity(drawer.leftDrawerViewController.view.layer.transform))
        XCTAssertEqual(drawer.maximumLeftDrawerWidth, Size.unfolded.width)
        XCTAssertEqual(drawer.centerContainerView?.frame.minX, Size.unfolded.width)
    }

    /// A transition during the open animation must not stop the drawer from opening.
    func testTransitionDuringOpenAnimationStillOpensTheDrawer() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer, size: HostWindow.defaultSize, open: .none)
        let width = drawer.maximumLeftDrawerWidth

        drawer.open(.left, animated: true, completion: nil)
        transition(drawer, to: Size.landscape)
        waitUntil { drawer.openSide == .left }

        XCTAssertEqual(drawer.centerContainerView?.frame.minX, width)
    }

    // MARK: - Status bar background view

    /// The test host shows no status bar, so the height comes from the top safe area inset.
    private func requireNoWindowScene(_ drawer: MMDrawerController) throws {
        let sceneStatusBarHeight = drawer.view.window?.windowScene?.statusBarManager?.statusBarFrame.height ?? 0
        try XCTSkipIf(sceneStatusBarHeight > 0, "the window scene shows a status bar")
    }

    func testStatusBarBackgroundUsesTheTopSafeAreaInset() throws {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer, size: HostWindow.defaultSize, open: .left)
        try requireNoWindowScene(drawer)
        let extraInset: CGFloat = 54
        drawer.additionalSafeAreaInsets.top = extraInset
        drawer.view.layoutIfNeeded()
        let height = drawer.view.safeAreaInsets.top
        XCTAssertGreaterThanOrEqual(height, extraInset)

        drawer.showsStatusBarBackgroundView = true

        XCTAssertEqual(drawer.dummyStatusBarView.frame.height, height)
        XCTAssertEqual(drawer.childControllerContainerView.frame.minY, height)
        XCTAssertEqual(drawer.leftDrawerViewController.mm_visibleDrawerFrame.height, HostWindow.defaultSize.height - height)
    }

    func testStatusBarBackgroundFollowsSafeAreaChanges() throws {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer, size: HostWindow.defaultSize, open: .left)
        try requireNoWindowScene(drawer)
        drawer.showsStatusBarBackgroundView = true
        let heightBefore = drawer.dummyStatusBarView.frame.height

        let extraInset: CGFloat = 47
        drawer.additionalSafeAreaInsets.top = extraInset
        drawer.view.layoutIfNeeded()

        let height = heightBefore + extraInset
        XCTAssertEqual(drawer.dummyStatusBarView.frame.height, height)
        XCTAssertEqual(drawer.childControllerContainerView.frame.minY, height)
        XCTAssertEqual(drawer.childControllerContainerView.frame.height, HostWindow.defaultSize.height - height)
    }

    /// Without a window there is no status bar and no safe area, so the fallback height applies.
    func testStatusBarBackgroundFallsBackWithoutAWindow() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        drawer.loadViewIfNeeded()

        drawer.showsStatusBarBackgroundView = true

        XCTAssertEqual(drawer.dummyStatusBarView.frame.height, MMDrawerDefaults.fallbackStatusBarHeight)
        XCTAssertEqual(drawer.childControllerContainerView.frame.minY, MMDrawerDefaults.fallbackStatusBarHeight)
    }

    // MARK: - Visual state scale

    func testSwingingDoorRasterizesAtTheDisplayScaleOfTheDrawer() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("traitOverrides needs iOS 17") }
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer, size: HostWindow.defaultSize, open: .none)
        let scale: CGFloat = 2
        drawer.traitOverrides.displayScale = scale
        drawer.view.layoutIfNeeded()

        let block = try XCTUnwrap(MMDrawerVisualState.swingingDoorVisualStateBlock())
        block(drawer, .left, 0.5)

        XCTAssertEqual(drawer.leftDrawerViewController.view.layer.rasterizationScale, scale)
    }
}
