import XCTest
import MMDrawerController

/// Lifecycle contract that uses only the public API.
final class LifecycleContractTests: XCTestCase {
    final class Spy: UIViewController {
        var events: [String] = []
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
    }

    final class AppLikeDrawer: MMDrawerController {
        let leftSpy = Spy()
        let centerSpy = Spy()
        override func viewDidLoad() {
            super.viewDidLoad()
            animationVelocity = view.bounds.width * 3
            leftDrawerViewController = leftSpy
            centerViewController = UINavigationController(rootViewController: centerSpy)
            maximumLeftDrawerWidth = view.bounds.width
            showsShadow = false
            open(.left, animated: false, completion: nil)
        }
    }

    private var window: UIWindow?

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    private func show(_ controller: UIViewController) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        self.window = window
    }

    private func spin(_ seconds: TimeInterval = 0.05) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private func appearance(_ spy: Spy) -> [String] {
        spy.events.filter { $0.hasSuffix("Appear") || $0.hasSuffix("Disappear") }
    }

    func testContractCenterAppearsOnce() {
        let center = Spy()
        let d = MMDrawerController(center: center, leftDrawerViewController: UIViewController())!
        show(d)
        XCTAssertEqual(center.events, ["willMove(parent)", "didMove(parent)", "willAppear", "didAppear"])
    }

    func testContractDrawerOpenClose() {
        let left = Spy()
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: left)!
        show(d)
        left.events.removeAll()
        d.open(.left, animated: false, completion: nil)
        spin()
        XCTAssertEqual(appearance(left), ["willAppear", "didAppear"])
        d.closeDrawer(animated: false, completion: nil)
        spin()
        XCTAssertEqual(appearance(left), ["willAppear", "didAppear", "willDisappear", "didDisappear"])
        XCTAssertTrue(left.view.isHidden)
    }

    func testContractReplaceCenterNotAnimated() {
        let old = Spy()
        let new = Spy()
        let d = MMDrawerController(center: old, leftDrawerViewController: UIViewController())!
        show(d)
        old.events.removeAll()
        d.setCenterView(new, withCloseAnimation: false, completion: nil)
        XCTAssertEqual(old.events, ["willMove(nil)", "willDisappear", "didDisappear", "didMove(nil)"])
        XCTAssertEqual(new.events, ["willMove(parent)", "willAppear", "didAppear", "didMove(parent)"])
    }

    func testContractReplaceCenterWithCloseAnimation() {
        let old = Spy()
        let new = Spy()
        let d = MMDrawerController(center: old, leftDrawerViewController: UIViewController())!
        show(d)
        d.open(.left, animated: false, completion: nil)
        spin()
        old.events.removeAll()
        var finished = false
        d.setCenterView(new, withCloseAnimation: true) { _ in finished = true }
        let deadline = Date().addingTimeInterval(3)
        while !finished && Date() < deadline { spin(0.01) }
        // UIKit reports didMove(nil) twice here.
        XCTAssertEqual(old.events, ["willDisappear", "willMove(nil)", "didMove(nil)", "didDisappear", "didMove(nil)"])
        XCTAssertEqual(new.events, ["willMove(parent)", "willAppear", "didAppear", "didMove(parent)"])
        XCTAssertEqual(d.openSide, .none)
    }

    func testContractReplaceCenterWithFullCloseAnimation() {
        let old = Spy()
        let new = Spy()
        let d = MMDrawerController(center: old, leftDrawerViewController: UIViewController())!
        show(d)
        d.open(.left, animated: false, completion: nil)
        spin()
        old.events.removeAll()
        var finished = false
        d.setCenterView(new, withFullCloseAnimation: true) { _ in finished = true }
        XCTAssertGreaterThan(d.visibleLeftDrawerWidth, d.maximumLeftDrawerWidth)
        let deadline = Date().addingTimeInterval(4)
        while !finished && Date() < deadline { spin(0.01) }
        XCTAssertTrue(finished)
        // UIKit reports didMove(nil) twice here.
        XCTAssertEqual(old.events, ["willDisappear", "willMove(nil)", "didMove(nil)", "didDisappear", "didMove(nil)"])
        XCTAssertEqual(new.events, ["willMove(parent)", "willAppear", "didAppear", "didMove(parent)"])
        XCTAssertEqual(d.openSide, .none)
    }

    func testContractReplaceLeftWhileOpen() {
        let oldLeft = Spy()
        let newLeft = Spy()
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: oldLeft)!
        show(d)
        d.open(.left, animated: false, completion: nil)
        spin()
        oldLeft.events.removeAll()
        d.leftDrawerViewController = newLeft
        XCTAssertEqual(oldLeft.events, ["willDisappear", "didDisappear", "willMove(nil)", "didMove(nil)"])
        XCTAssertEqual(newLeft.events, ["willMove(parent)", "willAppear", "didAppear", "didMove(parent)"])
        XCTAssertEqual(d.openSide, .left)
    }

    func testContractAppLikeSubclass() {
        let d = AppLikeDrawer(nibName: nil, bundle: nil)
        show(d)
        spin()
        XCTAssertEqual(d.openSide, .left)
        XCTAssertEqual(d.centerViewController.view.superview?.frame.minX, d.maximumLeftDrawerWidth)
        XCTAssertEqual(appearance(d.leftSpy), ["willAppear", "didAppear"])
        XCTAssertEqual(appearance(d.centerSpy), ["willAppear", "didAppear"])
    }

    func testContractBounceAppearance() {
        let left = Spy()
        let d = MMDrawerController(center: UIViewController(), leftDrawerViewController: left)!
        show(d)
        left.events.removeAll()
        var finished: Bool?
        d.bouncePreview(for: .left) { finished = $0 }
        let deadline = Date().addingTimeInterval(3)
        while finished == nil && Date() < deadline { spin(0.01) }
        XCTAssertEqual(finished, true)
        XCTAssertEqual(appearance(left), ["willAppear", "didAppear", "willDisappear", "didDisappear"])
    }
}
