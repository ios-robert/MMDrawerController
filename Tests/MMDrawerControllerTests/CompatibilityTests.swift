import XCTest
import MMDrawerController

/// KVO, the internal gesture delegate, Objective-C runtime names, secure restoration and edge cases.
final class CompatibilityTests: XCTestCase {
    /// The drawer controller does not adopt UIGestureRecognizerDelegate publicly, so subclasses may declare it.
    final class DelegateDeclaringSubclass: MMDrawerController, UIGestureRecognizerDelegate {}

    final class RejectingSubclass: MMDrawerController {
        var consulted = false
        override func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer!, shouldReceive touch: UITouch!) -> Bool {
            consulted = true
            return false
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

    func testOpenSideIsKeyValueObservable() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer)
        var observed: [MMDrawerSide] = []
        let observation = drawer.observe(\.openSide, options: [.new]) { controller, _ in
            observed.append(controller.openSide)
        }
        // The completion of a non-animated UIView animation still runs on the next run loop turn.
        drawer.open(.left, animated: false, completion: nil)
        spin()
        drawer.closeDrawer(animated: false, completion: nil)
        spin()
        observation.invalidate()
        XCTAssertEqual(observed, [.left, .none])
    }

    func testCenterViewControllerIsKeyValueObservable() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let newCenter = UIViewController()
        var notified = false
        let observation = drawer.observe(\.centerViewController, options: [.new]) { _, _ in notified = true }
        drawer.centerViewController = newCenter
        observation.invalidate()
        XCTAssertTrue(notified)
    }

    func testDrawerIsNotTheGestureDelegateButItsMethodIsConsulted() throws {
        let drawer = RejectingSubclass(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer)
        let pan = try XCTUnwrap(drawer.view.gestureRecognizers?.first { $0 is UIPanGestureRecognizer })
        let delegate = try XCTUnwrap(pan.delegate)
        XCTAssertFalse(delegate === drawer)
        XCTAssertEqual(delegate.gestureRecognizer?(pan, shouldReceive: UITouch()), false)
        XCTAssertTrue(drawer.consulted)
    }

    func testSubclassMayDeclareGestureDelegateConformance() {
        let drawer: UIGestureRecognizerDelegate = DelegateDeclaringSubclass(nibName: nil, bundle: nil)
        XCTAssertNotNil(drawer)
    }

    // MARK: - Minor review findings

    /// Without a center container the bounce still finishes and reports true.
    func testBouncePreviewWithoutCenterReportsTrue() {
        let drawer = MMDrawerController(nibName: nil, bundle: nil)
        drawer.leftDrawerViewController = UIViewController()
        show(drawer)
        var result: Bool?
        drawer.bouncePreview(for: .left) { result = $0 }
        spin(1)
        XCTAssertEqual(result, true)
    }

    /// The Objective-C runtime name is used by NSClassFromString and by the view debugger.
    func testCenterContainerViewHasObjectiveCRuntimeName() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        show(drawer)
        XCTAssertNotNil(NSClassFromString("MMDrawerCenterContainerView"))
        let names = drawer.view.subviews.flatMap { [$0] + $0.subviews }.map { NSStringFromClass(type(of: $0)) }
        XCTAssertTrue(names.contains("MMDrawerCenterContainerView"), "\(names)")
    }

    /// KVC and Interface Builder runtime attributes can set the gesture masks as integers.
    func testGestureModeMasksAreKeyValueCodingCompliant() {
        let drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController())!
        let openKey = "openDrawerGestureModeMask"
        let closeKey = "closeDrawerGestureModeMask"
        // Check the setters first: KVC on a missing key raises an Objective-C exception and stops the run.
        guard drawer.responds(to: NSSelectorFromString("setOpenDrawerGestureModeMask:")),
              drawer.responds(to: NSSelectorFromString("setCloseDrawerGestureModeMask:")) else {
            XCTFail("gesture masks are not visible to the Objective-C runtime")
            return
        }
        drawer.setValue(MMOpenDrawerGestureMode.bezelPanningCenterView.rawValue, forKey: openKey)
        drawer.setValue(MMCloseDrawerGestureMode.tapCenterView.rawValue, forKey: closeKey)
        XCTAssertEqual(drawer.openDrawerGestureModeMask, .bezelPanningCenterView)
        XCTAssertEqual(drawer.closeDrawerGestureModeMask, .tapCenterView)
        XCTAssertEqual(drawer.value(forKey: openKey) as? Int, MMOpenDrawerGestureMode.bezelPanningCenterView.rawValue)
        XCTAssertEqual(drawer.value(forKey: closeKey) as? Int, MMCloseDrawerGestureMode.tapCenterView.rawValue)
    }

    /// Stands in for UIKit's secure restoration coder. That coder stores children by reference and,
    /// like a secure keyed unarchiver, rejects decodeObject(forKey:) without a class check.
    final class SecureRestorationCoder: NSCoder {
        var values: [String: Any] = [:]
        private(set) var uncheckedDecodeKeys: [String] = []

        override var allowsKeyedCoding: Bool { true }
        override var requiresSecureCoding: Bool { true }
        override func encode(_ object: Any?, forKey key: String) { values[key] = object }
        override func encode(_ value: Int, forKey key: String) { values[key] = value }
        override func containsValue(forKey key: String) -> Bool { values[key] != nil }
        override func decodeInteger(forKey key: String) -> Int { values[key] as? Int ?? 0 }
        override func decodeObject(forKey key: String) -> Any? {
            uncheckedDecodeKeys.append(key)
            return nil
        }
        // Objective-C primitive behind decodeObject(of:forKey:): -decodeObjectOfClasses:forKey:.
        override func __decodeObject(ofClasses classes: Set<AnyHashable>?, forKey key: String) -> Any? {
            let allowed = (classes ?? []).compactMap { $0.base as? AnyClass }
            guard let value = values[key] as? NSObject,
                  allowed.contains(where: { value.isKind(of: $0) }) else { return nil }
            return value
        }
    }

    /// UIKit secure state restoration needs class-checked decoding of the child view controllers.
    func testDecodeRestorableStateWorksWithSecureCoder() {
        let left = UIViewController()
        let center = UIViewController()
        let source = MMDrawerController(center: center, leftDrawerViewController: left)!
        let coder = SecureRestorationCoder()
        source.encodeRestorableState(with: coder)

        let restored = MMDrawerController(nibName: nil, bundle: nil)
        restored.decodeRestorableState(with: coder)
        XCTAssertEqual(coder.uncheckedDecodeKeys, [])
        XCTAssertTrue(restored.leftDrawerViewController === left)
        XCTAssertTrue(restored.centerViewController === center)
    }

    /// open() without a drawer on that side does not hide the drawer that is open.
    func testOpenMissingSideKeepsOtherDrawerVisible() {
        let rightDrawer = UIViewController()
        let drawer = MMDrawerController(center: UIViewController(), rightDrawerViewController: rightDrawer)!
        show(drawer)
        drawer.open(.right, animated: false, completion: nil)
        spin()
        var result: Bool?
        drawer.open(.left, animated: false) { result = $0 }
        spin()
        XCTAssertEqual(result, false)
        XCTAssertEqual(drawer.openSide, .right)
        XCTAssertFalse(rightDrawer.view.isHidden)
    }
}
