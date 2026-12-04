import XCTest
import MMDrawerController

/// Compile-time check of the public API contract (Tests/APIReference/MMDrawerController-1.0.0.swiftinterface.txt).
/// Uses a plain `import` so only public members are visible. The functions are never called;
/// the test passes when this file compiles.
final class APISurfaceTests: XCTestCase {
    func testAPISurfaceCompiles() {
        XCTAssertNotNil(MMDrawerController.self)
    }

    // MARK: - Types

    private func compileOnlyTypes() {
        let sides: [MMDrawerSide] = [.none, .left, .right]
        _ = sides.map(\.rawValue)
        let openModes: [MMOpenDrawerGestureMode] = [.panningNavigationBar, .panningCenterView, .bezelPanningCenterView, .custom, .all]
        _ = MMOpenDrawerGestureMode(rawValue: openModes.first!.rawValue)
        let closeModes: [MMCloseDrawerGestureMode] = [.panningNavigationBar, .panningCenterView, .bezelPanningCenterView,
                                                     .tapNavigationBar, .tapCenterView, .panningDrawerView, .custom, .all]
        _ = MMCloseDrawerGestureMode(rawValue: closeModes.first!.rawValue)
        let interaction: [MMDrawerOpenCenterInteractionMode] = [.none, .full, .navigationBarOnly]
        _ = interaction.map(\.rawValue)
        let block: MMDrawerControllerDrawerVisualStateBlock = { _, _, _ in }
        _ = block
    }

    // MARK: - MMDrawerController

    private func compileOnlyUsage(_ d: MMDrawerController, _ vc: UIViewController) {
        _ = MMDrawerController(center: vc, leftDrawerViewController: vc, rightDrawerViewController: vc)
        _ = MMDrawerController(center: vc, leftDrawerViewController: vc)
        _ = MMDrawerController(center: vc, rightDrawerViewController: vc)

        d.centerViewController = vc
        d.leftDrawerViewController = vc
        d.rightDrawerViewController = vc
        let maximumLeftDrawerWidthValue = d.maximumLeftDrawerWidth
        d.maximumLeftDrawerWidth = maximumLeftDrawerWidthValue
        let maximumRightDrawerWidthValue = d.maximumRightDrawerWidth
        d.maximumRightDrawerWidth = maximumRightDrawerWidthValue
        _ = d.visibleLeftDrawerWidth
        _ = d.visibleRightDrawerWidth
        let animationVelocityValue = d.animationVelocity
        d.animationVelocity = animationVelocityValue
        let shouldStretchDrawerValue = d.shouldStretchDrawer
        d.shouldStretchDrawer = shouldStretchDrawerValue
        _ = d.openSide
        let openDrawerGestureModeMaskValue = d.openDrawerGestureModeMask
        d.openDrawerGestureModeMask = openDrawerGestureModeMaskValue
        let closeDrawerGestureModeMaskValue = d.closeDrawerGestureModeMask
        d.closeDrawerGestureModeMask = closeDrawerGestureModeMaskValue
        let centerHiddenInteractionModeValue = d.centerHiddenInteractionMode
        d.centerHiddenInteractionMode = centerHiddenInteractionModeValue
        let showsShadowValue = d.showsShadow
        d.showsShadow = showsShadowValue
        let shadowRadiusValue = d.shadowRadius
        d.shadowRadius = shadowRadiusValue
        let shadowOpacityValue = d.shadowOpacity
        d.shadowOpacity = shadowOpacityValue
        let shadowOffsetValue = d.shadowOffset
        d.shadowOffset = shadowOffsetValue
        let shadowColorValue = d.shadowColor
        d.shadowColor = shadowColorValue
        let showsStatusBarBackgroundViewValue = d.showsStatusBarBackgroundView
        d.showsStatusBarBackgroundView = showsStatusBarBackgroundViewValue
        let statusBarViewBackgroundColorValue = d.statusBarViewBackgroundColor
        d.statusBarViewBackgroundColor = statusBarViewBackgroundColorValue
        let bezelPanningCenterViewRangeValue = d.bezelPanningCenterViewRange
        d.bezelPanningCenterViewRange = bezelPanningCenterViewRangeValue
        let panVelocityXAnimationThresholdValue = d.panVelocityXAnimationThreshold
        d.panVelocityXAnimationThreshold = panVelocityXAnimationThresholdValue

        d.toggle(.left, animated: true, completion: nil)
        d.toggle(.left, animated: true) { _ in }
        d.closeDrawer(animated: true, completion: nil)
        d.open(.right, animated: false, completion: nil)
        d.setCenterView(vc, withCloseAnimation: true, completion: nil)
        d.setCenterView(vc, withFullCloseAnimation: true, completion: nil)
        d.setMaximumLeftDrawerWidth(200, animated: true, completion: nil)
        d.setMaximumRightDrawerWidth(200, animated: true, completion: nil)
        d.bouncePreview(for: .left, completion: nil)
        d.bouncePreview(for: .left, distance: 40, completion: nil)
        d.setDrawerVisualStateBlock { controller, side, percentVisible in _ = (controller, side, percentVisible) }
        d.setDrawerVisualStateBlock(MMDrawerVisualState.slideAndScaleBlock())
        d.setGestureCompletionBlock { controller, gesture in _ = (controller, gesture) }
        d.setGestureShouldRecognizeTouch { _, _, _ in true }

        // Subclass API.
        d.tapGestureCallback(UITapGestureRecognizer())
        d.panGestureCallback(UIPanGestureRecognizer())
        _ = d.gestureRecognizer(UIPanGestureRecognizer(), shouldReceive: UITouch())
        d.prepare(toPresentDrawer: .left, animated: true)
        d.closeDrawer(animated: true, velocity: 840, completion: nil)
        d.closeDrawer(animated: true, velocity: 840, animationOptions: .curveEaseInOut, completion: nil)
        d.open(.left, animated: true, velocity: 840, completion: nil)
        d.open(.left, animated: true, velocity: 840, animationOptions: .curveEaseInOut, completion: nil)
        // Added in 1.1.0.
        let width: CGFloat? = d.maximumDrawerWidth(for: .left, containerSize: CGSize(width: 390, height: 844))
        _ = width

        // Category.
        _ = vc.mm_drawerController
        _ = vc.mm_visibleDrawerFrame

        // Typical app call sites.
        _ = vc.mm_drawerController.leftDrawerViewController as UIViewController?
        if let c = d.centerViewController { _ = c.children }
        vc.mm_drawerController.open(.left, animated: true, completion: nil)
    }

    private func compileOnlyAsyncUsage(_ d: MMDrawerController, _ vc: UIViewController) async {
        _ = await d.toggle(.left, animated: true)
        _ = await d.closeDrawer(animated: true)
        _ = await d.open(.left, animated: true)
        _ = await d.setCenterView(vc, withCloseAnimation: true)
        _ = await d.setCenterView(vc, withFullCloseAnimation: true)
        _ = await d.setMaximumLeftDrawerWidth(200, animated: true)
        _ = await d.setMaximumRightDrawerWidth(200, animated: true)
        _ = await d.bouncePreview(for: .left)
        _ = await d.bouncePreview(for: .left, distance: 40)
        _ = await d.closeDrawer(animated: true, velocity: 840)
        _ = await d.open(.left, animated: true, velocity: 840)
    }

    // MARK: - MMDrawerVisualState

    private func compileOnlyVisualStates() {
        let blocks: [MMDrawerControllerDrawerVisualStateBlock?] = [
            MMDrawerVisualState.slideAndScaleBlock(),
            MMDrawerVisualState.slideVisualStateBlock(),
            MMDrawerVisualState.swingingDoorVisualStateBlock(),
            MMDrawerVisualState.parallaxVisualStateBlock(withParallaxFactor: 3),
        ]
        _ = blocks
    }

    // MARK: - MMDrawerBarButtonItem

    private func compileOnlyBarButtonItem(_ target: AnyObject) {
        let item: MMDrawerBarButtonItem? = MMDrawerBarButtonItem(target: target, action: #selector(NSObject.description))
        _ = item
    }

    @available(*, deprecated)
    private func compileOnlyDeprecatedBarButtonItem(_ item: MMDrawerBarButtonItem) {
        _ = item.menuButtonColor(for: .normal)
        item.setMenuButtonColor(.white, for: .normal)
        _ = item.shadowColor(for: .normal)
        item.setShadowColor(.black, for: .highlighted)
    }
}
