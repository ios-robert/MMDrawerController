// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

/// The drawer animations of the sample. The raw value is the row in the center table.
enum DrawerAnimationType: Int, CaseIterable {
    case none
    case slide
    case slideAndScale
    case swingingDoor
    case parallax

    var title: String {
        switch self {
        case .none: return "None"
        case .slide: return "Slide"
        case .slideAndScale: return "Slide and Scale"
        case .swingingDoor: return "Swinging Door"
        case .parallax: return "Parallax"
        }
    }
}

final class ExampleDrawerVisualStateManager {
    private static let parallaxFactor: CGFloat = 2.0
    private static let overshootThreshold: CGFloat = 1.0

    static let shared = ExampleDrawerVisualStateManager()

    var leftDrawerAnimationType: DrawerAnimationType = .parallax
    var rightDrawerAnimationType: DrawerAnimationType = .parallax

    private init() {}

    func drawerVisualStateBlock(for drawerSide: MMDrawerSide) -> MMDrawerControllerDrawerVisualStateBlock? {
        let animationType = drawerSide == .left ? leftDrawerAnimationType : rightDrawerAnimationType
        switch animationType {
        case .slide:
            return MMDrawerVisualState.slideVisualStateBlock()
        case .slideAndScale:
            return MMDrawerVisualState.slideAndScaleBlock()
        case .parallax:
            return MMDrawerVisualState.parallaxVisualStateBlock(withParallaxFactor: Self.parallaxFactor)
        case .swingingDoor:
            return MMDrawerVisualState.swingingDoorVisualStateBlock()
        case .none:
            return Self.stretchOnlyBlock
        }
    }

    /// No animation while the drawer opens; only the overshoot stretch is shown.
    private static let stretchOnlyBlock: MMDrawerControllerDrawerVisualStateBlock = { drawerController, drawerSide, percentVisible in
        var sideDrawerViewController: UIViewController?
        var maxDrawerWidth: CGFloat = 0
        if drawerSide == .left {
            sideDrawerViewController = drawerController?.leftDrawerViewController
            maxDrawerWidth = drawerController?.maximumLeftDrawerWidth ?? 0
        } else if drawerSide == .right {
            sideDrawerViewController = drawerController?.rightDrawerViewController
            maxDrawerWidth = drawerController?.maximumRightDrawerWidth ?? 0
        }

        var transform = CATransform3DIdentity
        if percentVisible > overshootThreshold {
            transform = CATransform3DMakeScale(percentVisible, 1, 1)
            let offset = maxDrawerWidth * (percentVisible - overshootThreshold) / 2
            if drawerSide == .left {
                transform = CATransform3DTranslate(transform, offset, 0, 0)
            } else if drawerSide == .right {
                transform = CATransform3DTranslate(transform, -offset, 0, 0)
            }
        }
        sideDrawerViewController?.view.layer.transform = transform
    }
}
