// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

#if DEBUG
import MMDrawerController
import UIKit

/// Puts the drawer in a fixed state for screenshot comparison (debug builds only).
///
/// Launch with `-MMScreenshotScenario <name>`. A name is `<base>` or `<base>-<animation>`:
/// base is `closed`, `left`, `right`, `leftHalf` or `rightHalf`; animation is a key of `animationTypes`.
/// The half states drive the real pan gesture handler with a stub recognizer at half of the drawer width.
enum ScreenshotScenario {
    static let launchArgument = "-MMScreenshotScenario"
    /// Delay after launch so the first layout is done before the scenario runs.
    static let applyDelay: TimeInterval = 1.0

    private static let separator: Character = "-"
    private static let halfOpenFraction: CGFloat = 0.5
    private static let animationTypes: [String: DrawerAnimationType] = [
        "none": .none,
        "slideAndScale": .slideAndScale,
        "slide": .slide,
        "swingingDoor": .swingingDoor,
        "parallax": .parallax,
    ]

    private enum Base: String {
        case closed
        case left
        case right
        case leftHalf
        case rightHalf
    }

    /// Returns the scenario name passed on the command line, if any.
    static func requestedScenario(in arguments: [String] = ProcessInfo.processInfo.arguments) -> String? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }

    static func apply(_ scenario: String, to drawerController: MMDrawerController) {
        let parts = scenario.split(separator: separator).map(String.init)
        if parts.count == 2, let animationType = animationTypes[parts[1]] {
            ExampleDrawerVisualStateManager.shared.leftDrawerAnimationType = animationType
            ExampleDrawerVisualStateManager.shared.rightDrawerAnimationType = animationType
        }
        guard let base = parts.first.flatMap(Base.init(rawValue:)) else { return }

        switch base {
        case .closed:
            break
        case .left:
            drawerController.open(.left, animated: false, completion: nil)
        case .right:
            drawerController.open(.right, animated: false, completion: nil)
        case .leftHalf, .rightHalf:
            let isLeft = base == .leftHalf
            let width = isLeft ? drawerController.maximumLeftDrawerWidth : drawerController.maximumRightDrawerWidth
            let direction: CGFloat = isLeft ? 1 : -1
            let pan = StubPanGestureRecognizer(target: nil, action: nil)
            pan.stubState = .began
            pan.stubTranslation = .zero
            drawerController.panGestureCallback(pan)
            pan.stubState = .changed
            pan.stubTranslation = CGPoint(x: direction * width * halfOpenFraction, y: 0)
            drawerController.panGestureCallback(pan)
        }
    }
}

/// A pan recognizer that reports a fixed state and translation.
private final class StubPanGestureRecognizer: UIPanGestureRecognizer {
    var stubState: UIGestureRecognizer.State = .possible
    var stubTranslation: CGPoint = .zero

    override var state: UIGestureRecognizer.State {
        get { stubState }
        set { stubState = newValue }
    }

    override func translation(in view: UIView?) -> CGPoint {
        stubTranslation
    }

    override func velocity(in view: UIView?) -> CGPoint {
        .zero
    }
}
#endif
