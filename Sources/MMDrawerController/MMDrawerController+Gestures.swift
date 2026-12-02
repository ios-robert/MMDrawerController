// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// Gesture helpers of the drawer controller (internal, not overridable).
extension MMDrawerController {
    func possibleCloseGestureModes(for gestureRecognizer: UIGestureRecognizer, with touch: UITouch) -> MMCloseDrawerGestureMode {
        let point = touch.location(in: childControllerContainerView)
        var modes: MMCloseDrawerGestureMode = []
        if gestureRecognizer is UITapGestureRecognizer {
            if isPointContainedWithinNavigationRect(point) {
                modes.insert(.tapNavigationBar)
            }
            if isPointContainedWithinCenterViewContentRect(point) {
                modes.insert(.tapCenterView)
            }
        } else if gestureRecognizer is UIPanGestureRecognizer {
            if isPointContainedWithinNavigationRect(point) {
                modes.insert(.panningNavigationBar)
            }
            if isPointContainedWithinCenterViewContentRect(point) {
                modes.insert(.panningCenterView)
            }
            if isPointContainedWithinRightBezelRect(point) && openSide == .left {
                modes.insert(.bezelPanningCenterView)
            }
            if isPointContainedWithinLeftBezelRect(point) && openSide == .right {
                modes.insert(.bezelPanningCenterView)
            }
            if !isPointContainedWithinCenterViewContentRect(point) && !isPointContainedWithinNavigationRect(point) {
                modes.insert(.panningDrawerView)
            }
        }
        if closeDrawerGestureModeMask.contains(.custom), let gestureShouldRecognizeTouch,
           gestureShouldRecognizeTouch(self, gestureRecognizer, touch) {
            modes.insert(.custom)
        }
        return modes
    }

    func possibleOpenGestureModes(for gestureRecognizer: UIGestureRecognizer, with touch: UITouch) -> MMOpenDrawerGestureMode {
        let point = touch.location(in: childControllerContainerView)
        var modes: MMOpenDrawerGestureMode = []
        if gestureRecognizer is UIPanGestureRecognizer {
            if isPointContainedWithinNavigationRect(point) {
                modes.insert(.panningNavigationBar)
            }
            if isPointContainedWithinCenterViewContentRect(point) {
                modes.insert(.panningCenterView)
            }
            if isPointContainedWithinLeftBezelRect(point) && leftDrawerViewController != nil {
                modes.insert(.bezelPanningCenterView)
            }
            if isPointContainedWithinRightBezelRect(point) && rightDrawerViewController != nil {
                modes.insert(.bezelPanningCenterView)
            }
        }
        if openDrawerGestureModeMask.contains(.custom), let gestureShouldRecognizeTouch,
           gestureShouldRecognizeTouch(self, gestureRecognizer, touch) {
            modes.insert(.custom)
        }
        return modes
    }

    func isPointContainedWithinNavigationRect(_ point: CGPoint) -> Bool {
        var navigationBarRect = CGRect.null
        if let navigationController = centerViewController as? UINavigationController {
            let navigationBar = navigationController.navigationBar
            navigationBarRect = navigationBar.convert(navigationBar.bounds, to: childControllerContainerView)
            navigationBarRect = navigationBarRect.intersection(childControllerContainerView.bounds)
        }
        return navigationBarRect.contains(point)
    }

    func isPointContainedWithinCenterViewContentRect(_ point: CGPoint) -> Bool {
        let centerViewContentRect = centerContainerFrame.intersection(childControllerContainerView.bounds)
        return centerViewContentRect.contains(point) && !isPointContainedWithinNavigationRect(point)
    }

    func isPointContainedWithinLeftBezelRect(_ point: CGPoint) -> Bool {
        let (leftBezelRect, _) = childControllerContainerView.bounds.divided(atDistance: bezelPanningCenterViewRange, from: .minXEdge)
        return leftBezelRect.contains(point) && isPointContainedWithinCenterViewContentRect(point)
    }

    func isPointContainedWithinRightBezelRect(_ point: CGPoint) -> Bool {
        let (rightBezelRect, _) = childControllerContainerView.bounds.divided(atDistance: bezelPanningCenterViewRange, from: .maxXEdge)
        return rightBezelRect.contains(point) && isPointContainedWithinCenterViewContentRect(point)
    }
}
