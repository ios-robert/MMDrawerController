// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// Ready-made drawer visual state blocks for `setDrawerVisualStateBlock(_:)`.
@objc(MMDrawerVisualState)
open class MMDrawerVisualState: NSObject {
    private static let slideAndScaleMinimumScale: CGFloat = 0.90
    private static let slideAndScaleMaximumDistance: CGFloat = 50
    private static let swingingDoorPerspective: CGFloat = -1.0 / 1000.0
    private static let leftSwingingDoorAnchorPoint = CGPoint(x: 1, y: 0.5)
    private static let rightSwingingDoorAnchorPoint = CGPoint(x: 0, y: 0.5)
    private static let slideParallaxFactor: CGFloat = 1

    /// The drawer slides in from 50 points, scales up from 90% and fades in.
    @objc(slideAndScaleVisualStateBlock)
    open class func slideAndScaleBlock() -> MMDrawerControllerDrawerVisualStateBlock! {
        return { drawerController, drawerSide, percentVisible in
            let minScale = slideAndScaleMinimumScale
            let scale = minScale + (percentVisible * (1.0 - minScale))
            let scaleTransform = CATransform3DMakeScale(scale, scale, scale)

            let maxDistance = slideAndScaleMaximumDistance
            let distance = maxDistance * percentVisible
            var translateTransform = CATransform3DIdentity
            var sideDrawerViewController: UIViewController?
            if drawerSide == .left {
                sideDrawerViewController = drawerController?.leftDrawerViewController
                translateTransform = CATransform3DMakeTranslation(maxDistance - distance, 0, 0)
            } else if drawerSide == .right {
                sideDrawerViewController = drawerController?.rightDrawerViewController
                translateTransform = CATransform3DMakeTranslation(-(maxDistance - distance), 0, 0)
            }

            sideDrawerViewController?.view.layer.transform = CATransform3DConcat(scaleTransform, translateTransform)
            sideDrawerViewController?.view.alpha = percentVisible
        }
    }

    /// The drawer slides in together with the center (parallax factor 1).
    @objc open class func slideVisualStateBlock() -> MMDrawerControllerDrawerVisualStateBlock! {
        parallaxVisualStateBlock(withParallaxFactor: slideParallaxFactor)
    }

    /// The drawer swings in like a door hinged on the center side.
    @objc open class func swingingDoorVisualStateBlock() -> MMDrawerControllerDrawerVisualStateBlock! {
        return { drawerController, drawerSide, percentVisible in
            let sideDrawerViewController: UIViewController?
            let anchorPoint: CGPoint
            let maxDrawerWidth: CGFloat
            let xOffset: CGFloat
            let angle: CGFloat

            if drawerSide == .left {
                sideDrawerViewController = drawerController?.leftDrawerViewController
                anchorPoint = leftSwingingDoorAnchorPoint
                maxDrawerWidth = max(drawerController?.maximumLeftDrawerWidth ?? 0, drawerController?.visibleLeftDrawerWidth ?? 0)
                xOffset = -(maxDrawerWidth / 2.0) + maxDrawerWidth * percentVisible
                angle = -CGFloat.pi / 2 + (percentVisible * CGFloat.pi / 2)
            } else {
                sideDrawerViewController = drawerController?.rightDrawerViewController
                anchorPoint = rightSwingingDoorAnchorPoint
                maxDrawerWidth = max(drawerController?.maximumRightDrawerWidth ?? 0, drawerController?.visibleRightDrawerWidth ?? 0)
                xOffset = (maxDrawerWidth / 2.0) - maxDrawerWidth * percentVisible
                angle = CGFloat.pi / 2 - (percentVisible * CGFloat.pi / 2)
            }

            guard let layer = sideDrawerViewController?.view.layer else { return }
            layer.anchorPoint = anchorPoint
            layer.shouldRasterize = true
            // The scale of the display that shows the drawer controller; 0 until it has a trait environment.
            let displayScale = drawerController?.traitCollection.displayScale ?? 0
            layer.rasterizationScale = displayScale > 0 ? displayScale : layer.contentsScale

            var swingingDoorTransform = CATransform3DIdentity
            if percentVisible <= 1 {
                var identity = CATransform3DIdentity
                identity.m34 = swingingDoorPerspective
                let rotateTransform = CATransform3DRotate(identity, angle, 0, 1, 0)
                let translateTransform = CATransform3DMakeTranslation(xOffset, 0, 0)
                swingingDoorTransform = CATransform3DConcat(rotateTransform, translateTransform)
            } else {
                var overshootTransform = CATransform3DMakeScale(percentVisible, 1, 1)
                // The modifier is an integer, so the sign is the only part that counts.
                let scalingModifier: CGFloat = drawerSide == .right ? -1 : 1
                overshootTransform = CATransform3DTranslate(overshootTransform, scalingModifier * maxDrawerWidth / 2, 0, 0)
                swingingDoorTransform = overshootTransform
            }
            layer.transform = swingingDoorTransform
        }
    }

    /// The drawer slides in slower than the center. `parallaxFactor` must be 1 or more.
    @objc open class func parallaxVisualStateBlock(withParallaxFactor parallaxFactor: CGFloat) -> MMDrawerControllerDrawerVisualStateBlock! {
        return { drawerController, drawerSide, percentVisible in
            // Debug-only check (assertions are off in release builds).
            assert(parallaxFactor >= 1.0, "parallaxFactor must be 1 or more")
            var transform = CATransform3DIdentity
            var sideDrawerViewController: UIViewController?
            if drawerSide == .left {
                sideDrawerViewController = drawerController?.leftDrawerViewController
                let maximumWidth = drawerController?.maximumLeftDrawerWidth ?? 0
                let distance = max(maximumWidth, drawerController?.visibleLeftDrawerWidth ?? 0)
                if percentVisible <= 1 {
                    transform = CATransform3DMakeTranslation(-distance / parallaxFactor + (distance * percentVisible / parallaxFactor), 0, 0)
                } else {
                    transform = CATransform3DMakeScale(percentVisible, 1, 1)
                    transform = CATransform3DTranslate(transform, maximumWidth * (percentVisible - 1) / 2, 0, 0)
                }
            } else if drawerSide == .right {
                sideDrawerViewController = drawerController?.rightDrawerViewController
                let maximumWidth = drawerController?.maximumRightDrawerWidth ?? 0
                let distance = max(maximumWidth, drawerController?.visibleRightDrawerWidth ?? 0)
                if percentVisible <= 1 {
                    transform = CATransform3DMakeTranslation(distance / parallaxFactor - (distance * percentVisible) / parallaxFactor, 0, 0)
                } else {
                    transform = CATransform3DMakeScale(percentVisible, 1, 1)
                    transform = CATransform3DTranslate(transform, -maximumWidth * (percentVisible - 1) / 2, 0, 0)
                }
            }
            sideDrawerViewController?.view.layer.transform = transform
        }
    }
}
