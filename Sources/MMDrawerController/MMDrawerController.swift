// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// `MMDrawerController` is a side drawer navigation container view controller.
///
/// It holds up to three child view controllers: center, left drawer and right drawer.
/// See the README for details on gestures, interaction modes and state restoration.
@objc(MMDrawerController)
open class MMDrawerController: UIViewController {

    // MARK: - Storage

    var _centerViewController: UIViewController?
    var _leftDrawerViewController: UIViewController?
    var _rightDrawerViewController: UIViewController?
    var _maximumLeftDrawerWidth: CGFloat = 0
    var _maximumRightDrawerWidth: CGFloat = 0
    var _openSide: MMDrawerSide = .none
    var _showsStatusBarBackgroundView = false
    var _statusBarViewBackgroundColor: UIColor?
    var _childControllerContainerView: UIView?
    var _dummyStatusBarView: UIView?

    /// View that holds the center view controller's view. Created with the first center view controller.
    var centerContainerView: MMDrawerCenterContainerView?
    var startingPanRect: CGRect = .null
    var drawerVisualState: MMDrawerControllerDrawerVisualStateBlock?
    var gestureShouldRecognizeTouch: ((MMDrawerController?, UIGestureRecognizer?, UITouch?) -> Bool)?
    var gestureCompletion: ((MMDrawerController?, UIGestureRecognizer?) -> Void)?
    /// Duration of the size transition in progress, used for the shadow path animation.
    private var sizeTransitionDuration: TimeInterval = 0

    /// Strong reference: gesture recognizers hold their delegate weakly.
    private lazy var gestureDelegateProxy = MMDrawerGestureRecognizerDelegate(drawerController: self)
    var isAnimatingDrawer = false {
        didSet { view.isUserInteractionEnabled = !isAnimatingDrawer }
    }

    // MARK: - Public properties

    /// The center view controller. The drawer controller manages its size and position.
    @objc open dynamic var centerViewController: UIViewController! {
        get { _centerViewController }
        set { setCenterViewController(newValue, animated: false) }
    }

    /// The left drawer view controller. Its size follows `maximumLeftDrawerWidth`.
    @objc open dynamic var leftDrawerViewController: UIViewController! {
        get { _leftDrawerViewController }
        set { setDrawerViewController(newValue, for: .left) }
    }

    /// The right drawer view controller. Its size follows `maximumRightDrawerWidth`.
    @objc open dynamic var rightDrawerViewController: UIViewController! {
        get { _rightDrawerViewController }
        set { setDrawerViewController(newValue, for: .right) }
    }

    /// The maximum width of the left drawer. Default 280. Returns 0 when there is no left drawer.
    @objc open dynamic var maximumLeftDrawerWidth: CGFloat {
        get { leftDrawerViewController != nil ? _maximumLeftDrawerWidth : 0 }
        set { setMaximumLeftDrawerWidth(newValue, animated: false, completion: nil) }
    }

    /// The maximum width of the right drawer. Default 280. Returns 0 when there is no right drawer.
    @objc open dynamic var maximumRightDrawerWidth: CGFloat {
        get { rightDrawerViewController != nil ? _maximumRightDrawerWidth : 0 }
        set { setMaximumRightDrawerWidth(newValue, animated: false, completion: nil) }
    }

    /// The visible width of the left drawer. Can be greater than the maximum during a full close animation.
    @objc open dynamic var visibleLeftDrawerWidth: CGFloat {
        max(0, centerContainerFrame.minX)
    }

    /// The visible width of the right drawer. Can be greater than the maximum during a full close animation.
    @objc open dynamic var visibleRightDrawerWidth: CGFloat {
        if centerContainerFrame.minX < 0 {
            return childControllerContainerView.bounds.width - centerContainerFrame.maxX
        }
        return 0
    }

    /// Animation velocity of the open and close methods, in points per second. Default 840.
    @objc open dynamic var animationVelocity: CGFloat = 0

    /// When true, the pan gesture stretches past the maximum drawer width. Default true.
    @objc open dynamic var shouldStretchDrawer = false

    /// The side that is open now.
    @objc open internal(set) dynamic var openSide: MMDrawerSide {
        get { _openSide }
        set {
            guard _openSide != newValue else { return }
            _openSide = newValue
            centerContainerView?.openSide = newValue
            if newValue == .none {
                leftDrawerViewController?.view.isHidden = true
                rightDrawerViewController?.view.isHidden = true
            }
            setNeedsStatusBarAppearanceUpdate()
        }
    }

    /// How a user can open a drawer with gestures. Default: none.
    open var openDrawerGestureModeMask: MMOpenDrawerGestureMode = []

    /// How a user can close a drawer with gestures. Default: none.
    open var closeDrawerGestureModeMask: MMCloseDrawerGestureMode = []

    // The masks are Swift option sets, which Objective-C cannot see. These integer bridges use the
    // same names, so key-value coding and Interface Builder runtime attributes (Number) work.
    @objc(openDrawerGestureModeMask)
    private var openDrawerGestureModeMaskRawValue: Int {
        get { openDrawerGestureModeMask.rawValue }
        set { openDrawerGestureModeMask = MMOpenDrawerGestureMode(rawValue: newValue) }
    }

    @objc(closeDrawerGestureModeMask)
    private var closeDrawerGestureModeMaskRawValue: Int {
        get { closeDrawerGestureModeMask.rawValue }
        set { closeDrawerGestureModeMask = MMCloseDrawerGestureMode(rawValue: newValue) }
    }

    /// How the user can interact with the center view controller while a drawer is open. Default: navigation bar only.
    @objc open dynamic var centerHiddenInteractionMode: MMDrawerOpenCenterInteractionMode = .none {
        didSet {
            if oldValue != centerHiddenInteractionMode {
                centerContainerView?.centerInteractionMode = centerHiddenInteractionMode
            }
        }
    }

    /// Draws a shadow off the center view controller while a drawer is open. Default true.
    @objc open dynamic var showsShadow = false {
        didSet { updateShadowForCenterView() }
    }

    /// Shadow radius of the center view controller. Default 10.
    @objc open dynamic var shadowRadius: CGFloat = 0 {
        didSet { updateShadowForCenterView() }
    }

    /// Shadow opacity of the center view controller. Default 0.8.
    @objc open dynamic var shadowOpacity: CGFloat = 0 {
        didSet { updateShadowForCenterView() }
    }

    /// Shadow offset of the center view controller. Default (0, -3).
    @objc open dynamic var shadowOffset: CGSize = .zero {
        didSet { updateShadowForCenterView() }
    }

    /// Shadow color of the center view controller. Default black.
    @objc open dynamic var shadowColor: UIColor! {
        didSet { updateShadowForCenterView() }
    }

    /// Shows a background view under the status bar and moves the child content below it. Default false.
    @objc open dynamic var showsStatusBarBackgroundView: Bool {
        get { _showsStatusBarBackgroundView }
        set {
            guard newValue != _showsStatusBarBackgroundView else { return }
            _showsStatusBarBackgroundView = newValue
            layoutStatusBarBackground()
            dummyStatusBarView.isHidden = !newValue
        }
    }

    /// Height of the status bar area: the top status bar of the window scene, else the top safe area inset,
    /// else `MMDrawerDefaults.fallbackStatusBarHeight`.
    var statusBarBackgroundHeight: CGFloat {
        if let statusBarFrame = view.window?.windowScene?.statusBarManager?.statusBarFrame,
           statusBarFrame.height > 0,
           statusBarFrame.width >= statusBarFrame.height {
            return statusBarFrame.height
        }
        let topInset = view.safeAreaInsets.top
        return topInset > 0 ? topInset : MMDrawerDefaults.fallbackStatusBarHeight
    }

    /// Space that the status bar background view takes at the top of the child content.
    var statusBarBackgroundInset: CGFloat {
        _showsStatusBarBackgroundView ? statusBarBackgroundHeight : 0
    }

    /// Places the child container below the status bar background view, or at the top when it is hidden.
    func layoutStatusBarBackground() {
        let inset = statusBarBackgroundInset
        var frame = childControllerContainerView.frame
        frame.origin.y = inset
        frame.size.height = view.bounds.height - inset
        childControllerContainerView.frame = frame
        if let statusBarView = _dummyStatusBarView {
            statusBarView.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: statusBarBackgroundHeight)
        }
    }

    /// Color of the status bar background view. Default black.
    @objc open dynamic var statusBarViewBackgroundColor: UIColor! {
        get {
            if _statusBarViewBackgroundColor == nil {
                _statusBarViewBackgroundColor = .black
            }
            return _statusBarViewBackgroundColor
        }
        set {
            _statusBarViewBackgroundColor = newValue
            dummyStatusBarView.backgroundColor = _statusBarViewBackgroundColor
        }
    }

    /// Width of the bezel area for the bezel panning gesture modes. Default 20.
    @objc open dynamic var bezelPanningCenterViewRange: CGFloat = 0

    /// Velocity above which a pan release opens or closes the drawer. Default 200.
    @objc open dynamic var panVelocityXAnimationThreshold: CGFloat = 0

    // MARK: - Init

    public override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        commonSetup()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonSetup()
    }

    /// Creates a drawer controller with a center, a left drawer and a right drawer view controller.
    /// - Parameter centerViewController: Must not be nil.
    @objc(initWithCenterViewController:leftDrawerViewController:rightDrawerViewController:)
    public convenience init!(center centerViewController: UIViewController!,
                             leftDrawerViewController: UIViewController!,
                             rightDrawerViewController: UIViewController!) {
        assert(centerViewController != nil, "centerViewController must not be nil")
        self.init(nibName: nil, bundle: nil)
        self.centerViewController = centerViewController
        self.leftDrawerViewController = leftDrawerViewController
        self.rightDrawerViewController = rightDrawerViewController
    }

    /// Creates a drawer controller with a center and a left drawer view controller.
    @objc(initWithCenterViewController:leftDrawerViewController:)
    public convenience init!(center centerViewController: UIViewController!, leftDrawerViewController: UIViewController!) {
        self.init(center: centerViewController, leftDrawerViewController: leftDrawerViewController, rightDrawerViewController: nil)
    }

    /// Creates a drawer controller with a center and a right drawer view controller.
    @objc(initWithCenterViewController:rightDrawerViewController:)
    public convenience init!(center centerViewController: UIViewController!, rightDrawerViewController: UIViewController!) {
        self.init(center: centerViewController, leftDrawerViewController: nil, rightDrawerViewController: rightDrawerViewController)
    }

    func commonSetup() {
        maximumLeftDrawerWidth = MMDrawerDefaults.width
        maximumRightDrawerWidth = MMDrawerDefaults.width
        animationVelocity = MMDrawerDefaults.animationVelocity
        showsShadow = true
        shouldStretchDrawer = true
        openDrawerGestureModeMask = []
        closeDrawerGestureModeMask = []
        centerHiddenInteractionMode = .navigationBarOnly
        shadowOpacity = MMDrawerDefaults.shadowOpacity
        shadowRadius = MMDrawerDefaults.shadowRadius
        shadowOffset = MMDrawerDefaults.shadowOffset
        shadowColor = .black
        bezelPanningCenterViewRange = MMDrawerDefaults.bezelRange
        panVelocityXAnimationThreshold = MMDrawerDefaults.panVelocityXAnimationThreshold
    }

    // MARK: - State restoration

    open override func encodeRestorableState(with coder: NSCoder) {
        super.encodeRestorableState(with: coder)
        if let leftDrawer = leftDrawerViewController {
            coder.encode(leftDrawer, forKey: MMDrawerDefaults.restorationLeftDrawerKey)
        }
        if let rightDrawer = rightDrawerViewController {
            coder.encode(rightDrawer, forKey: MMDrawerDefaults.restorationRightDrawerKey)
        }
        if let center = centerViewController {
            coder.encode(center, forKey: MMDrawerDefaults.restorationCenterKey)
        }
        coder.encode(openSide.rawValue, forKey: MMDrawerDefaults.restorationOpenSideKey)
    }

    open override func decodeRestorableState(with coder: NSCoder) {
        super.decodeRestorableState(with: coder)
        // Class-checked decoding: UIKit secure state restoration rejects decodeObject(forKey:).
        if let controller = coder.decodeObject(of: UIViewController.self, forKey: MMDrawerDefaults.restorationLeftDrawerKey) {
            leftDrawerViewController = controller
        }
        if let controller = coder.decodeObject(of: UIViewController.self, forKey: MMDrawerDefaults.restorationRightDrawerKey) {
            rightDrawerViewController = controller
        }
        if let controller = coder.decodeObject(of: UIViewController.self, forKey: MMDrawerDefaults.restorationCenterKey) {
            centerViewController = controller
        }
        let rawOpenSide = coder.decodeInteger(forKey: MMDrawerDefaults.restorationOpenSideKey)
        if rawOpenSide != MMDrawerSide.none.rawValue, let side = MMDrawerSide(rawValue: rawOpenSide) {
            self.open(side, animated: false, completion: nil)
        }
    }

    // MARK: - Open / close

    /// Opens or closes `drawerSide`. If the other drawer is open, nothing happens and the completion gets false.
    @objc(toggleDrawerSide:animated:completion:)
    open func toggle(_ drawerSide: MMDrawerSide, animated: Bool, completion: ((Bool) -> Void)!) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        if openSide == .none {
            self.open(drawerSide, animated: animated, completion: completion)
        } else if (drawerSide == .left && openSide == .left) || (drawerSide == .right && openSide == .right) {
            closeDrawer(animated: animated, completion: completion)
        } else {
            completion?(false)
        }
    }

    /// Closes the open drawer.
    @objc(closeDrawerAnimated:completion:)
    open func closeDrawer(animated: Bool, completion: ((Bool) -> Void)!) {
        closeDrawer(animated: animated, velocity: animationVelocity, animationOptions: .curveEaseInOut, completion: completion)
    }

    /// Opens `drawerSide`.
    @objc(openDrawerSide:animated:completion:)
    open func open(_ drawerSide: MMDrawerSide, animated: Bool, completion: ((Bool) -> Void)!) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        self.open(drawerSide, animated: animated, velocity: animationVelocity, animationOptions: .curveEaseInOut, completion: completion)
    }

    /// Closes the open drawer with a given velocity and animation options. Overrides must call super.
    @objc(closeDrawerAnimated:velocity:animationOptions:completion:)
    open func closeDrawer(animated: Bool, velocity: CGFloat, animationOptions options: UIView.AnimationOptions = [], completion: (@Sendable (Bool) -> Void)!) {
        if isAnimatingDrawer {
            completion?(false)
            return
        }
        isAnimatingDrawer = animated
        let newFrame = childControllerContainerView.bounds

        let distance = abs(centerContainerFrame.minX)
        let duration = max(TimeInterval(distance / abs(velocity)), MMDrawerDefaults.minimumAnimationDuration)

        let leftDrawerVisible = centerContainerFrame.minX > 0
        let rightDrawerVisible = centerContainerFrame.minX < 0

        var visibleSide = MMDrawerSide.none
        var percentVisible: CGFloat = 0
        if leftDrawerVisible {
            percentVisible = max(0, centerContainerFrame.minX / maximumLeftDrawerWidth)
            visibleSide = .left
        } else if rightDrawerVisible {
            let visibleDrawerPoints = centerContainerFrame.width - centerContainerFrame.maxX
            percentVisible = max(0, visibleDrawerPoints / maximumRightDrawerWidth)
            visibleSide = .right
        }

        let sideDrawerViewController = sideDrawerViewController(for: visibleSide)
        updateDrawerVisualState(for: visibleSide, percentVisible: percentVisible)
        sideDrawerViewController?.beginAppearanceTransition(false, animated: animated)

        UIView.animate(withDuration: animated ? duration : 0, delay: 0, options: options, animations: {
            self.setNeedsStatusBarAppearanceUpdate()
            self.centerContainerView?.frame = newFrame
            self.updateDrawerVisualState(for: visibleSide, percentVisible: 0)
        }, completion: { finished in
            sideDrawerViewController?.endAppearanceTransition()
            self.openSide = .none
            self.resetDrawerVisualState(for: visibleSide)
            self.isAnimatingDrawer = false
            completion?(finished)
        })
    }

    /// Opens `drawerSide` with a given velocity and animation options. Overrides must call super.
    @objc(openDrawerSide:animated:velocity:animationOptions:completion:)
    open func open(_ drawerSide: MMDrawerSide, animated: Bool, velocity: CGFloat, animationOptions options: UIView.AnimationOptions = [], completion: (@Sendable (Bool) -> Void)!) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        if isAnimatingDrawer {
            completion?(false)
            return
        }
        guard let sideDrawerViewController = sideDrawerViewController(for: drawerSide) else {
            // No drawer on this side: report false and keep the drawer controller interactive.
            completion?(false)
            return
        }
        isAnimatingDrawer = animated
        if openSide != drawerSide {
            prepare(toPresentDrawer: drawerSide, animated: animated)
        }

        let oldFrame = centerContainerFrame
        var newFrame = centerContainerFrame
        if drawerSide == .left {
            newFrame.origin.x = maximumLeftDrawerWidth
        } else {
            newFrame.origin.x = 0 - maximumRightDrawerWidth
        }

        let distance = abs(oldFrame.minX - newFrame.origin.x)
        let duration = max(TimeInterval(distance / abs(velocity)), MMDrawerDefaults.minimumAnimationDuration)

        UIView.animate(withDuration: animated ? duration : 0, delay: 0, options: options, animations: {
            self.setNeedsStatusBarAppearanceUpdate()
            self.centerContainerView?.frame = newFrame
            self.updateDrawerVisualState(for: drawerSide, percentVisible: 1)
        }, completion: { finished in
            // End the appearance transition only if the drawer was not open yet.
            if drawerSide != self.openSide {
                sideDrawerViewController.endAppearanceTransition()
            }
            self.openSide = drawerSide
            self.resetDrawerVisualState(for: drawerSide)
            self.isAnimatingDrawer = false
            completion?(finished)
        })
    }

    // MARK: - Async variants

    @nonobjc open func toggle(_ drawerSide: MMDrawerSide, animated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            toggle(drawerSide, animated: animated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func closeDrawer(animated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            closeDrawer(animated: animated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func open(_ drawerSide: MMDrawerSide, animated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            self.open(drawerSide, animated: animated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func closeDrawer(animated: Bool, velocity: CGFloat, animationOptions options: UIView.AnimationOptions = []) async -> Bool {
        await withCheckedContinuation { continuation in
            closeDrawer(animated: animated, velocity: velocity, animationOptions: options) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func open(_ drawerSide: MMDrawerSide, animated: Bool, velocity: CGFloat, animationOptions options: UIView.AnimationOptions = []) async -> Bool {
        await withCheckedContinuation { continuation in
            self.open(drawerSide, animated: animated, velocity: velocity, animationOptions: options) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func setCenterView(_ centerViewController: UIViewController!, withCloseAnimation closeAnimated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            setCenterView(centerViewController, withCloseAnimation: closeAnimated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func setCenterView(_ newCenterViewController: UIViewController!, withFullCloseAnimation fullCloseAnimated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            setCenterView(newCenterViewController, withFullCloseAnimation: fullCloseAnimated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func setMaximumLeftDrawerWidth(_ width: CGFloat, animated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            setMaximumLeftDrawerWidth(width, animated: animated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func setMaximumRightDrawerWidth(_ width: CGFloat, animated: Bool) async -> Bool {
        await withCheckedContinuation { continuation in
            setMaximumRightDrawerWidth(width, animated: animated) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func bouncePreview(for drawerSide: MMDrawerSide) async -> Bool {
        await withCheckedContinuation { continuation in
            bouncePreview(for: drawerSide) { continuation.resume(returning: $0) }
        }
    }

    @nonobjc open func bouncePreview(for drawerSide: MMDrawerSide, distance: CGFloat) async -> Bool {
        await withCheckedContinuation { continuation in
            bouncePreview(for: drawerSide, distance: distance) { continuation.resume(returning: $0) }
        }
    }

    // MARK: - Updating the center view controller

    /// When `animated` is false, this method sends all appearance calls itself.
    /// Otherwise the calling method sends them, because it has more context.
    func setCenterViewController(_ newCenterViewController: UIViewController?, animated: Bool) {
        if _centerViewController === newCenterViewController {
            return
        }

        if centerContainerView == nil {
            // Reading the bounds can load the view, and viewDidLoad can set a center view controller.
            // Check again after reading the bounds so that only one container is created.
            let centerFrame = childControllerContainerView.bounds
            if centerContainerView == nil {
                let container = MMDrawerCenterContainerView(frame: centerFrame)
                container.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                container.backgroundColor = .clear
                container.openSide = openSide
                container.centerInteractionMode = centerHiddenInteractionMode
                centerContainerView = container
                childControllerContainerView.addSubview(container)
            }
        }

        if let oldCenterViewController = _centerViewController {
            oldCenterViewController.willMove(toParent: nil)
            if !animated {
                oldCenterViewController.beginAppearanceTransition(false, animated: false)
            }
            oldCenterViewController.view.removeFromSuperview()
            if !animated {
                oldCenterViewController.endAppearanceTransition()
            }
            oldCenterViewController.removeFromParent()
        }

        _centerViewController = newCenterViewController
        guard let center = newCenterViewController, let container = centerContainerView else {
            return
        }

        addChild(center)
        center.view.frame = childControllerContainerView.bounds
        container.addSubview(center.view)
        childControllerContainerView.bringSubviewToFront(container)
        center.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        updateShadowForCenterView()

        if !animated {
            // When the drawer controller is off screen, viewWillAppear sends the appearance calls.
            if view.window != nil {
                center.beginAppearanceTransition(true, animated: false)
                center.endAppearanceTransition()
            }
            center.didMove(toParent: self)
        }
    }

    /// Sets a new center view controller and closes the open drawer.
    @objc(setCenterViewController:withCloseAnimation:completion:)
    open func setCenterView(_ centerViewController: UIViewController!, withCloseAnimation closeAnimated: Bool, completion: ((Bool) -> Void)!) {
        var animated = closeAnimated
        if openSide == .none {
            // No drawer is open, so there is nothing to animate.
            animated = false
        }

        let forwardAppearanceMethodsToCenterViewController = _centerViewController !== centerViewController
        let oldCenterViewController = _centerViewController

        if animated && forwardAppearanceMethodsToCenterViewController {
            oldCenterViewController?.beginAppearanceTransition(false, animated: false)
        }

        setCenterViewController(centerViewController, animated: animated)

        if animated && forwardAppearanceMethodsToCenterViewController {
            oldCenterViewController?.endAppearanceTransition()
        }

        if animated {
            updateDrawerVisualState(for: openSide, percentVisible: 1)
            if forwardAppearanceMethodsToCenterViewController {
                self.centerViewController?.beginAppearanceTransition(true, animated: animated)
            }
            closeDrawer(animated: animated) { finished in
                if forwardAppearanceMethodsToCenterViewController {
                    self.centerViewController?.endAppearanceTransition()
                    self.centerViewController?.didMove(toParent: self)
                }
                completion?(finished)
            }
        } else {
            completion?(true)
        }
    }

    /// Sets a new center view controller. The center first slides fully off screen, then closes.
    @objc(setCenterViewController:withFullCloseAnimation:completion:)
    open func setCenterView(_ newCenterViewController: UIViewController!, withFullCloseAnimation fullCloseAnimated: Bool, completion: ((Bool) -> Void)!) {
        let animated = fullCloseAnimated
        guard openSide != .none && animated else {
            setCenterViewController(newCenterViewController, animated: animated)
            if openSide != .none {
                closeDrawer(animated: animated, completion: completion)
            } else {
                completion?(true)
            }
            return
        }

        let forwardAppearanceMethodsToCenterViewController = _centerViewController !== newCenterViewController
        let sideDrawerViewController = sideDrawerViewController(for: openSide)

        var targetClosePoint: CGFloat = 0
        if openSide == .right {
            targetClosePoint = -childControllerContainerView.bounds.width
        } else if openSide == .left {
            targetClosePoint = childControllerContainerView.bounds.width
        }

        let distance = abs(centerContainerFrame.origin.x - targetClosePoint)
        let firstDuration = animationDuration(forAnimationDistance: distance)

        var newCenterRect = centerContainerFrame
        isAnimatingDrawer = animated

        let oldCenterViewController = _centerViewController
        if forwardAppearanceMethodsToCenterViewController {
            oldCenterViewController?.beginAppearanceTransition(false, animated: animated)
        }
        newCenterRect.origin.x = targetClosePoint
        UIView.animate(withDuration: firstDuration, delay: 0, options: .curveEaseInOut, animations: {
            self.centerContainerView?.frame = newCenterRect
            sideDrawerViewController?.view.frame = self.childControllerContainerView.bounds
        }, completion: { _ in
            let oldCenterRect = self.centerContainerFrame
            self.setCenterViewController(newCenterViewController, animated: animated)
            self.centerContainerView?.frame = oldCenterRect
            self.updateDrawerVisualState(for: self.openSide, percentVisible: 1)
            if forwardAppearanceMethodsToCenterViewController {
                oldCenterViewController?.endAppearanceTransition()
                self.centerViewController?.beginAppearanceTransition(true, animated: animated)
            }
            sideDrawerViewController?.beginAppearanceTransition(false, animated: animated)
            UIView.animate(withDuration: self.animationDuration(forAnimationDistance: self.childControllerContainerView.bounds.width),
                           delay: MMDrawerDefaults.fullAnimationDelay,
                           options: .curveEaseInOut,
                           animations: {
                self.centerContainerView?.frame = self.childControllerContainerView.bounds
                self.updateDrawerVisualState(for: self.openSide, percentVisible: 0)
            }, completion: { finished in
                if forwardAppearanceMethodsToCenterViewController {
                    self.centerViewController?.endAppearanceTransition()
                    self.centerViewController?.didMove(toParent: self)
                }
                sideDrawerViewController?.endAppearanceTransition()
                self.resetDrawerVisualState(for: self.openSide)
                if let drawer = sideDrawerViewController {
                    drawer.view.frame = drawer.mm_visibleDrawerFrame
                }
                self.openSide = .none
                self.isAnimatingDrawer = false
                completion?(finished)
            })
        })
    }

    // MARK: - Size

    /// Sets the maximum width of the left drawer. When the left drawer is open, the center moves to the new width.
    @objc(setMaximumLeftDrawerWidth:animated:completion:)
    open func setMaximumLeftDrawerWidth(_ width: CGFloat, animated: Bool, completion: ((Bool) -> Void)!) {
        setMaximumDrawerWidth(width, for: .left, animated: animated, completion: completion)
    }

    /// Sets the maximum width of the right drawer. When the right drawer is open, the center moves to the new width.
    @objc(setMaximumRightDrawerWidth:animated:completion:)
    open func setMaximumRightDrawerWidth(_ width: CGFloat, animated: Bool, completion: ((Bool) -> Void)!) {
        setMaximumDrawerWidth(width, for: .right, animated: animated, completion: completion)
    }

    func setMaximumDrawerWidth(_ width: CGFloat, for drawerSide: MMDrawerSide, animated: Bool, completion: ((Bool) -> Void)?) {
        assert(width > 0, "width must be greater than 0")
        assert(drawerSide != .none, "drawerSide must not be .none")

        let sideDrawerViewController = sideDrawerViewController(for: drawerSide)
        var oldWidth: CGFloat = 0
        var drawerSideOriginCorrection: CGFloat = 1
        if drawerSide == .left {
            oldWidth = _maximumLeftDrawerWidth
            _maximumLeftDrawerWidth = width
        } else if drawerSide == .right {
            oldWidth = _maximumRightDrawerWidth
            _maximumRightDrawerWidth = width
            drawerSideOriginCorrection = -1
        }

        let duration = animationDuration(forAnimationDistance: abs(width - oldWidth))

        if openSide == drawerSide {
            var newCenterRect = centerContainerFrame
            newCenterRect.origin.x = drawerSideOriginCorrection * width
            UIView.animate(withDuration: animated ? duration : 0, delay: 0, options: .curveEaseInOut, animations: {
                self.centerContainerView?.frame = newCenterRect
                if let drawer = sideDrawerViewController {
                    drawer.view.frame = drawer.mm_visibleDrawerFrame
                }
            }, completion: { finished in
                completion?(finished)
            })
        } else {
            if let drawer = sideDrawerViewController {
                drawer.view.frame = drawer.mm_visibleDrawerFrame
            }
            completion?(true)
        }
    }

    // MARK: - Bounce

    /// Bounces the center to show a preview of `drawerSide`, with the default distance of 50 points.
    @objc(bouncePreviewForDrawerSide:completion:)
    open func bouncePreview(for drawerSide: MMDrawerSide, completion: ((Bool) -> Void)!) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        bouncePreview(for: drawerSide, distance: MMDrawerDefaults.bounceDistance, completion: completion)
    }

    /// Bounces the center to show a preview of `drawerSide`, with a given distance.
    @objc(bouncePreviewForDrawerSide:distance:completion:)
    open func bouncePreview(for drawerSide: MMDrawerSide, distance: CGFloat, completion: ((Bool) -> Void)!) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        guard let sideDrawerViewController = sideDrawerViewController(for: drawerSide), openSide == .none else {
            completion?(false)
            return
        }
        prepare(toPresentDrawer: drawerSide, animated: true)
        updateDrawerVisualState(for: drawerSide, percentVisible: 1)

        CATransaction.begin()
        CATransaction.setCompletionBlock {
            sideDrawerViewController.endAppearanceTransition()
            sideDrawerViewController.beginAppearanceTransition(false, animated: false)
            sideDrawerViewController.endAppearanceTransition()
            completion?(true)
        }
        // Without a center container there is nothing to bounce. The transaction still finishes,
        // so the completion gets true.
        if let container = centerContainerView {
            let modifier: CGFloat = drawerSide == .left ? 1 : -1
            let animation = Self.bounceKeyFrameAnimation(forDistance: distance * modifier, on: container)
            container.layer.add(animation, forKey: Self.bounceAnimationKey)
        }
        CATransaction.commit()
    }

    // MARK: - Blocks

    /// Sets the block that updates the drawer visual state while a drawer opens or closes.
    @objc open func setDrawerVisualStateBlock(_ drawerVisualStateBlock: ((MMDrawerController?, MMDrawerSide, CGFloat) -> Void)!) {
        drawerVisualState = drawerVisualStateBlock
    }

    /// Sets the block that is called after a gesture opens or closes a drawer.
    @objc open func setGestureCompletionBlock(_ gestureCompletionBlock: ((MMDrawerController?, UIGestureRecognizer?) -> Void)!) {
        gestureCompletion = gestureCompletionBlock
    }

    /// Sets the block that decides custom gestures (`.custom` in the gesture masks).
    @objc(setGestureShouldRecognizeTouchBlock:)
    open func setGestureShouldRecognizeTouch(_ gestureShouldRecognizeTouchBlock: ((MMDrawerController?, UIGestureRecognizer?, UITouch?) -> Bool)!) {
        gestureShouldRecognizeTouch = gestureShouldRecognizeTouchBlock
    }

    // MARK: - Appearance forwarding

    open override var shouldAutomaticallyForwardAppearanceMethods: Bool { false }

    // MARK: - View lifecycle

    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupGestureRecognizers()
    }

    /// Keeps the status bar background view as tall as the status bar area. Overrides must call super.
    open override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        if _showsStatusBarBackgroundView {
            layoutStatusBarBackground()
        }
    }

    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        centerViewController?.beginAppearanceTransition(true, animated: animated)
        if openSide == .left {
            leftDrawerViewController?.beginAppearanceTransition(true, animated: animated)
        } else if openSide == .right {
            rightDrawerViewController?.beginAppearanceTransition(true, animated: animated)
        }
    }

    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateShadowForCenterView()
        centerViewController?.endAppearanceTransition()
        if openSide == .left {
            leftDrawerViewController?.endAppearanceTransition()
        } else if openSide == .right {
            rightDrawerViewController?.endAppearanceTransition()
        }
    }

    open override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        centerViewController?.beginAppearanceTransition(false, animated: animated)
        if openSide == .left {
            leftDrawerViewController?.beginAppearanceTransition(false, animated: animated)
        } else if openSide == .right {
            rightDrawerViewController?.beginAppearanceTransition(false, animated: animated)
        }
    }

    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        centerViewController?.endAppearanceTransition()
        if openSide == .left {
            leftDrawerViewController?.endAppearanceTransition()
        } else if openSide == .right {
            rightDrawerViewController?.endAppearanceTransition()
        }
    }

    // MARK: - Size transitions

    open override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        prepareDrawerForSizeTransition(to: size)
        sizeTransitionDuration = coordinator.transitionDuration
        coordinator.animate(alongsideTransition: { _ in
            self.animateDrawerAlongsideSizeTransition(to: size)
            self.applyMaximumDrawerWidths(for: size)
            self.layoutDrawerFrames(for: size)
        }, completion: nil)
    }

    /// Applies the widths that `maximumDrawerWidth(for:containerSize:)` returns for a container size.
    func applyMaximumDrawerWidths(for size: CGSize) {
        for side in [MMDrawerSide.left, .right] where sideDrawerViewController(for: side) != nil {
            let currentWidth = side == .left ? _maximumLeftDrawerWidth : _maximumRightDrawerWidth
            guard let width = maximumDrawerWidth(for: side, containerSize: size),
                  width > 0,
                  width != currentWidth else { continue }
            setMaximumDrawerWidth(width, for: side, animated: false, completion: nil)
        }
    }

    /// Sets the center container frame for the open side and the drawer frames, for a drawer controller view size.
    /// While a drawer animates, the animation sets the final frames, so this method does nothing.
    func layoutDrawerFrames(for size: CGSize) {
        guard !isAnimatingDrawer else { return }
        let viewBounds = CGRect(origin: .zero, size: size)
        if let container = centerContainerView {
            var centerFrame = CGRect(x: 0, y: 0, width: size.width, height: size.height - statusBarBackgroundInset)
            switch openSide {
            case .left: centerFrame.origin.x = maximumLeftDrawerWidth
            case .right: centerFrame.origin.x = -maximumRightDrawerWidth
            default: break
            }
            container.frame = centerFrame
        }
        for side in [MMDrawerSide.left, .right] {
            sideDrawerViewController(for: side)?.view.frame = visibleDrawerFrame(for: side, viewBounds: viewBounds)
        }
    }

    /// Frame of the drawer view of `drawerSide` for the bounds of the drawer controller view.
    func visibleDrawerFrame(for drawerSide: MMDrawerSide, viewBounds: CGRect) -> CGRect {
        var rect = viewBounds
        rect.size.height -= statusBarBackgroundInset
        switch drawerSide {
        case .left:
            rect.size.width = maximumLeftDrawerWidth
        case .right:
            rect.size.width = maximumRightDrawerWidth
            rect.origin.x = viewBounds.width - rect.size.width
        default:
            return .null
        }
        return rect
    }

    /// Returns the maximum width of `drawerSide` for a container size, or nil to keep the current width.
    /// The drawer controller calls this method during every size transition and applies a value greater than 0.
    /// The default implementation returns nil, so the drawer widths do not change.
    open func maximumDrawerWidth(for drawerSide: MMDrawerSide, containerSize: CGSize) -> CGFloat? {
        nil
    }

    /// Cancels a pan in progress and resets the visual state of the open drawer. Overrides must call super.
    open func prepareDrawerForSizeTransition(to size: CGSize) {
        var gestureInProgress = false
        for gesture in view.gestureRecognizers ?? [] where gesture.state == .changed {
            gesture.isEnabled = false
            gesture.isEnabled = true
            gestureInProgress = true
        }
        if gestureInProgress {
            resetDrawerVisualState(for: openSide)
        }
    }

        /// Animates the shadow path to the new size. Runs inside the transition animation. Overrides must call super.
    open func animateDrawerAlongsideSizeTransition(to size: CGSize) {
        guard showsShadow, let container = centerContainerView else { return }
        let oldShadowPath = container.layer.shadowPath
        updateShadowForCenterView()
        if let oldShadowPath {
            let transition = CABasicAnimation(keyPath: Self.shadowPathKeyPath)
            transition.fromValue = oldShadowPath
            transition.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            transition.duration = sizeTransitionDuration
            container.layer.add(transition, forKey: Self.shadowPathTransitionKey)
        }
    }

    // MARK: - Status bar

    open override var childForStatusBarStyle: UIViewController? {
        childViewController(for: openSide)
    }

    open override var childForStatusBarHidden: UIViewController? {
        childViewController(for: openSide)
    }

    // MARK: - Gesture handlers (subclass API)

    /// Closes the open drawer on tap. Overrides must call super.
    @objc open func tapGestureCallback(_ tapGesture: UITapGestureRecognizer!) {
        if openSide != .none && !isAnimatingDrawer {
            closeDrawer(animated: true) { _ in
                self.gestureCompletion?(self, tapGesture)
            }
        }
    }

    /// Moves the center with the pan and finishes the open or close on release. Overrides must call super.
    @objc open func panGestureCallback(_ panGesture: UIPanGestureRecognizer!) {
        switch panGesture.state {
        case .began:
            if isAnimatingDrawer {
                panGesture.isEnabled = false
                break
            }
            startingPanRect = centerContainerFrame
            fallthrough
        case .changed:
            view.isUserInteractionEnabled = false
            var newFrame = startingPanRect
            let translatedPoint = panGesture.translation(in: centerContainerView)
            newFrame.origin.x = roundedOriginX(forDrawerConstraints: startingPanRect.minX + translatedPoint.x)
            newFrame = newFrame.integral
            let xOffset = newFrame.origin.x

            var visibleSide = MMDrawerSide.none
            var percentVisible: CGFloat = 0
            if xOffset > 0 {
                visibleSide = .left
                percentVisible = xOffset / maximumLeftDrawerWidth
            } else if xOffset < 0 {
                visibleSide = .right
                percentVisible = abs(xOffset) / maximumRightDrawerWidth
            }
            let visibleSideDrawerViewController = sideDrawerViewController(for: visibleSide)

            if openSide != visibleSide {
                // Handle the disappearing of the visible drawer.
                let sideDrawerViewController = sideDrawerViewController(for: openSide)
                sideDrawerViewController?.beginAppearanceTransition(false, animated: false)
                sideDrawerViewController?.endAppearanceTransition()

                // The drawer is about to become visible.
                prepare(toPresentDrawer: visibleSide, animated: false)
                visibleSideDrawerViewController?.endAppearanceTransition()
                openSide = visibleSide
            } else if visibleSide == .none {
                openSide = .none
            }

            updateDrawerVisualState(for: visibleSide, percentVisible: percentVisible)

            centerContainerView?.center = CGPoint(x: newFrame.midX, y: newFrame.midY)

            var flooredFrame = centerContainerFrame
            flooredFrame.origin.x = floor(flooredFrame.origin.x)
            flooredFrame.origin.y = floor(flooredFrame.origin.y)
            centerContainerView?.frame = flooredFrame
        case .ended, .cancelled:
            startingPanRect = .null
            let velocity = panGesture.velocity(in: childControllerContainerView)
            finishAnimationForPanGesture(withXVelocity: velocity.x) { _ in
                self.gestureCompletion?(self, panGesture)
            }
            view.isUserInteractionEnabled = true
        default:
            break
        }
    }

    /// Decides if a gesture recognizer of the drawer controller receives a touch, from the gesture masks. Overrides must call super.
    @objc(gestureRecognizer:shouldReceiveTouch:)
    open func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer!, shouldReceive touch: UITouch!) -> Bool {
        if openSide == .none {
            let possibleOpenGestureModes = possibleOpenGestureModes(for: gestureRecognizer, with: touch)
            return !openDrawerGestureModeMask.intersection(possibleOpenGestureModes).isEmpty
        } else {
            let possibleCloseGestureModes = possibleCloseGestureModes(for: gestureRecognizer, with: touch)
            return !closeDrawerGestureModeMask.intersection(possibleCloseGestureModes).isEmpty
        }
    }

    /// Prepares `drawer` to appear: hides the other drawer, resets the visual state and begins the appearance transition.
    /// Overrides must call super.
    @objc(prepareToPresentDrawer:animated:)
    open func prepare(toPresentDrawer drawer: MMDrawerSide, animated: Bool) {
        var drawerToHide = MMDrawerSide.none
        if drawer == .left {
            drawerToHide = .right
        } else if drawer == .right {
            drawerToHide = .left
        }

        let sideDrawerViewControllerToPresent = sideDrawerViewController(for: drawer)
        let sideDrawerViewControllerToHide = sideDrawerViewController(for: drawerToHide)

        if let hiddenView = sideDrawerViewControllerToHide?.view {
            childControllerContainerView.sendSubviewToBack(hiddenView)
            hiddenView.isHidden = true
        }
        sideDrawerViewControllerToPresent?.view.isHidden = false
        resetDrawerVisualState(for: drawer)
        if let presented = sideDrawerViewControllerToPresent {
            presented.view.frame = presented.mm_visibleDrawerFrame
        }
        updateDrawerVisualState(for: drawer, percentVisible: 0)
        sideDrawerViewControllerToPresent?.beginAppearanceTransition(true, animated: animated)
    }

    // MARK: - Internal views

    /// View that holds the drawers and the center container. Created on first use.
    var childControllerContainerView: UIView {
        if let container = _childControllerContainerView {
            return container
        }
        // Reading the bounds can load the view, and viewDidLoad can create the container.
        // Check again after reading the bounds so that only one container is created.
        let childContainerViewFrame = view.bounds
        if let container = _childControllerContainerView {
            return container
        }
        let container = UIView(frame: childContainerViewFrame)
        container.backgroundColor = .clear
        container.autoresizingMask = [.flexibleHeight, .flexibleWidth]
        view.addSubview(container)
        _childControllerContainerView = container
        return container
    }

    /// Background view under the status bar. Created on first use.
    var dummyStatusBarView: UIView {
        if let statusBarView = _dummyStatusBarView {
            return statusBarView
        }
        let statusBarView = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: statusBarBackgroundHeight))
        statusBarView.autoresizingMask = .flexibleWidth
        statusBarView.backgroundColor = statusBarViewBackgroundColor
        statusBarView.isHidden = !_showsStatusBarBackgroundView
        view.addSubview(statusBarView)
        _dummyStatusBarView = statusBarView
        return statusBarView
    }

    /// Frame of the center container, or `.zero` before the first center view controller is set.
    var centerContainerFrame: CGRect {
        centerContainerView?.frame ?? .zero
    }

    // MARK: - Containment helpers

    func setDrawerViewController(_ viewController: UIViewController?, for drawerSide: MMDrawerSide) {
        assert(drawerSide != .none, "drawerSide must not be .none")
        let currentSideViewController = sideDrawerViewController(for: drawerSide)
        if currentSideViewController === viewController {
            return
        }

        if let current = currentSideViewController {
            current.beginAppearanceTransition(false, animated: false)
            current.view.removeFromSuperview()
            current.endAppearanceTransition()
            current.willMove(toParent: nil)
            current.removeFromParent()
        }

        var autoresizingMask: UIView.AutoresizingMask = []
        if drawerSide == .left {
            _leftDrawerViewController = viewController
            autoresizingMask = [.flexibleRightMargin, .flexibleHeight]
        } else if drawerSide == .right {
            _rightDrawerViewController = viewController
            autoresizingMask = [.flexibleLeftMargin, .flexibleHeight]
        }

        guard let viewController else { return }
        addChild(viewController)
        if openSide == drawerSide, let container = centerContainerView,
           childControllerContainerView.subviews.contains(container) {
            childControllerContainerView.insertSubview(viewController.view, belowSubview: container)
            viewController.beginAppearanceTransition(true, animated: false)
            viewController.endAppearanceTransition()
        } else {
            childControllerContainerView.addSubview(viewController.view)
            childControllerContainerView.sendSubviewToBack(viewController.view)
            viewController.view.isHidden = true
        }
        viewController.didMove(toParent: self)
        viewController.view.autoresizingMask = autoresizingMask
        viewController.view.frame = viewController.mm_visibleDrawerFrame
    }

    func sideDrawerViewController(for drawerSide: MMDrawerSide) -> UIViewController? {
        drawerSide == .none ? nil : childViewController(for: drawerSide)
    }

    func childViewController(for drawerSide: MMDrawerSide) -> UIViewController? {
        switch drawerSide {
        case .left: return leftDrawerViewController
        case .right: return rightDrawerViewController
        case .none: return centerViewController
        }
    }

    func setupGestureRecognizers() {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panGestureCallback(_:)))
        pan.delegate = gestureDelegateProxy
        view.addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(target: self, action: #selector(tapGestureCallback(_:)))
        tap.delegate = gestureDelegateProxy
        view.addGestureRecognizer(tap)
    }

    func updateShadowForCenterView() {
        guard let centerView = centerContainerView else { return }
        if showsShadow {
            centerView.layer.masksToBounds = false
            centerView.layer.shadowRadius = shadowRadius
            centerView.layer.shadowOpacity = Float(shadowOpacity)
            centerView.layer.shadowOffset = shadowOffset
            centerView.layer.shadowColor = shadowColor?.cgColor
            // Only update the shadow path when it has to change (for example after a size change).
            if let shadowPath = centerView.layer.shadowPath {
                if shadowPath.boundingBox != centerView.bounds {
                    centerView.layer.shadowPath = UIBezierPath(rect: centerView.bounds).cgPath
                }
            } else {
                centerView.layer.shadowPath = UIBezierPath(rect: centerView.bounds).cgPath
            }
        } else if centerView.layer.shadowPath != nil {
            centerView.layer.shadowRadius = 0
            centerView.layer.shadowOpacity = 0
            centerView.layer.shadowOffset = MMDrawerDefaults.shadowOffset
            centerView.layer.shadowPath = nil
            centerView.layer.masksToBounds = true
        }
    }

    static let bounceAnimationKey = "bouncing"
    static let shadowPathKeyPath = "shadowPath"
    static let shadowPathTransitionKey = "transition"
}

/// Gesture recognizer delegate of the drawer controller.
///
/// The drawer controller does not adopt UIGestureRecognizerDelegate publicly. A separate object keeps the
/// conformance out of the public API, so subclasses can still declare it, and forwards to the open
/// `gestureRecognizer(_:shouldReceive:)` method so subclass overrides are still consulted.
final class MMDrawerGestureRecognizerDelegate: NSObject, UIGestureRecognizerDelegate {
    weak var drawerController: MMDrawerController?

    init(drawerController: MMDrawerController) {
        self.drawerController = drawerController
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        drawerController?.gestureRecognizer(gestureRecognizer, shouldReceive: touch) ?? false
    }
}
