import UIKit
@testable import MMDrawerController

/// Records the containment and appearance callbacks a child view controller receives.
class LifecycleSpyViewController: UIViewController {
    private(set) var events: [String] = []

    var appearanceEvents: [String] { events.filter { $0.hasSuffix("Appear") || $0.hasSuffix("Disappear") } }

    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); events.append("willAppear") }
    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); events.append("didAppear") }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); events.append("willDisappear") }
    override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); events.append("didDisappear") }
    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent); events.append(parent == nil ? "willMove(nil)" : "willMove(parent)")
    }
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent); events.append(parent == nil ? "didMove(nil)" : "didMove(parent)")
    }

    func clearEvents() { events.removeAll() }
}

/// Puts a view controller in a window so that appearance callbacks run.
enum HostWindow {
    static let defaultSize = CGSize(width: 390, height: 844)

    @discardableResult
    static func show(_ viewController: UIViewController, size: CGSize = defaultSize) -> UIWindow {
        let window = UIWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = viewController
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }
}

/// Runs the main run loop until the condition is true or the timeout passes.
func waitUntil(timeout: TimeInterval = 3, _ condition: () -> Bool) {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() && Date() < deadline {
        RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    }
}

/// Drawer subclass configured like a typical app: full width left drawer opened in viewDidLoad.
final class StoryboardDrawerController: MMDrawerController {
    let leftSpy = LifecycleSpyViewController()
    let centerSpy = LifecycleSpyViewController()
    private(set) var widthInViewDidLoad: CGFloat = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        widthInViewDidLoad = view.bounds.width
        animationVelocity = view.bounds.width * 3
        leftDrawerViewController = leftSpy
        centerViewController = UINavigationController(rootViewController: centerSpy)
        maximumLeftDrawerWidth = view.bounds.width
        showsShadow = false
        open(.left, animated: false, completion: nil)
    }
}

/// Pan recognizer whose state, translation and velocity are set by the test.
final class StubPanGestureRecognizer: UIPanGestureRecognizer {
    var stubState: UIGestureRecognizer.State = .possible
    var stubTranslation: CGPoint = .zero
    var stubVelocity: CGPoint = .zero

    override var state: UIGestureRecognizer.State {
        get { stubState }
        set { stubState = newValue }
    }
    override func translation(in view: UIView?) -> CGPoint { stubTranslation }
    override func velocity(in view: UIView?) -> CGPoint { stubVelocity }
}

/// Touch that reports a fixed location in the drawer container view.
final class StubTouch: UITouch {
    let point: CGPoint
    init(point: CGPoint) { self.point = point; super.init() }
    override func location(in view: UIView?) -> CGPoint { point }
}

/// Transition coordinator that runs the alongside animation at once and records the call order.
final class FakeTransitionCoordinator: NSObject, UIViewControllerTransitionCoordinator {
    var log: [String] = []
    let container = UIView()

    var isAnimated: Bool { true }
    var presentationStyle: UIModalPresentationStyle { .none }
    var initiallyInteractive: Bool { false }
    var isInterruptible: Bool { false }
    var isInteractive: Bool { false }
    var isCancelled: Bool { false }
    var transitionDuration: TimeInterval { 0.3 }
    var percentComplete: CGFloat { 0 }
    var completionVelocity: CGFloat { 1 }
    var completionCurve: UIView.AnimationCurve { .easeInOut }
    var containerView: UIView { container }
    var targetTransform: CGAffineTransform { .identity }

    func viewController(forKey key: UITransitionContextViewControllerKey) -> UIViewController? { nil }
    func view(forKey key: UITransitionContextViewKey) -> UIView? { nil }

    func animate(alongsideTransition animation: ((UIViewControllerTransitionCoordinatorContext) -> Void)?,
                 completion: ((UIViewControllerTransitionCoordinatorContext) -> Void)? = nil) -> Bool {
        log.append("animateBegin")
        animation?(self)
        log.append("animateEnd")
        completion?(self)
        return true
    }

    func animateAlongsideTransition(in view: UIView?,
                                    animation: ((UIViewControllerTransitionCoordinatorContext) -> Void)?,
                                    completion: ((UIViewControllerTransitionCoordinatorContext) -> Void)? = nil) -> Bool {
        animate(alongsideTransition: animation, completion: completion)
    }

    func notifyWhenInteractionEnds(_ handler: @escaping (UIViewControllerTransitionCoordinatorContext) -> Void) {}
    func notifyWhenInteractionChanges(_ handler: @escaping (UIViewControllerTransitionCoordinatorContext) -> Void) {}
}
