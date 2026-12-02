// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

final class NavigationController: UINavigationController {
    override var preferredStatusBarStyle: UIStatusBarStyle {
        mm_drawerController?.showsStatusBarBackgroundView == true ? .lightContent : .default
    }
}
