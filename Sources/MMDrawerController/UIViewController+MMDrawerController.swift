// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

extension UIViewController {
    /// The nearest `MMDrawerController` in the parent chain, or nil when the view controller is not inside a drawer controller.
    @objc open var mm_drawerController: MMDrawerController! {
        var parentViewController = parent
        while let current = parentViewController {
            if let drawerController = current as? MMDrawerController {
                return drawerController
            }
            parentViewController = current.parent
        }
        return nil
    }

    /// The frame a drawer view controller gets inside its drawer controller, or `CGRect.null`
    /// when the view controller is not a drawer (or the root of a drawer navigation controller).
    @objc open var mm_visibleDrawerFrame: CGRect {
        guard let drawerController = mm_drawerController else {
            return .null
        }
        let navigation = navigationController
        if let leftDrawer = drawerController.leftDrawerViewController,
           self === leftDrawer || (navigation != nil && navigation === leftDrawer) {
            var rect = drawerController.view.bounds
            rect.size.width = drawerController.maximumLeftDrawerWidth
            if drawerController.showsStatusBarBackgroundView {
                rect.size.height -= MMDrawerDefaults.statusBarHeight
            }
            return rect
        } else if let rightDrawer = drawerController.rightDrawerViewController,
                  self === rightDrawer || (navigation != nil && navigation === rightDrawer) {
            var rect = drawerController.view.bounds
            rect.size.width = drawerController.maximumRightDrawerWidth
            rect.origin.x = drawerController.view.bounds.width - rect.size.width
            if drawerController.showsStatusBarBackgroundView {
                rect.size.height -= MMDrawerDefaults.statusBarHeight
            }
            return rect
        } else {
            return .null
        }
    }
}
