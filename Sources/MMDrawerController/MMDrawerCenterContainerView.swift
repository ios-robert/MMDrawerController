// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// Container of the center view. Blocks touches on the center content while a drawer is open,
/// according to the center interaction mode.
@objc(MMDrawerCenterContainerView)
final class MMDrawerCenterContainerView: UIView {
    var centerInteractionMode: MMDrawerOpenCenterInteractionMode = .none
    var openSide: MMDrawerSide = .none

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        var hitView = super.hitTest(point, with: event)
        if hitView != nil && openSide != .none {
            let navigationBar = navigationBarContainedWithinSubviews(of: self)
            let navigationBarFrame = navigationBar.map { $0.convert($0.bounds, to: self) } ?? .null
            if (centerInteractionMode == .navigationBarOnly && !navigationBarFrame.contains(point)) ||
                centerInteractionMode == .none {
                hitView = nil
            }
        }
        return hitView
    }

    /// The check is made on the parent view inside the loop over its subviews.
    private func navigationBarContainedWithinSubviews(of view: UIView) -> UINavigationBar? {
        var navigationBar: UINavigationBar?
        for subview in view.subviews {
            if let bar = view as? UINavigationBar {
                navigationBar = bar
                break
            } else {
                navigationBar = navigationBarContainedWithinSubviews(of: subview)
                if navigationBar != nil {
                    break
                }
            }
        }
        return navigationBar
    }
}
