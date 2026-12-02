// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// Animation helpers of the drawer controller (internal, not overridable).
extension MMDrawerController {
    /// Bounce curve of the preview animation, in 1/128 of the bounce distance.
    private static let bounceFactors: [CGFloat] = [0, 32, 60, 83, 100, 114, 124, 128, 128, 124, 114, 100, 83, 60, 32,
                                                   0, 24, 42, 54, 62, 64, 62, 54, 42, 24, 0, 18, 28, 32, 28, 18, 0]
    private static let bounceFactorScale: CGFloat = 128
    private static let bounceDuration: CFTimeInterval = 0.8
    /// Constant of the overshoot curve below the square root.
    private static let overshootCurveConstant: CGFloat = 15000

    static func bounceKeyFrameAnimation(forDistance distance: CGFloat, on view: UIView) -> CAKeyframeAnimation {
        let values = bounceFactors.map { NSNumber(value: Double($0 / bounceFactorScale * distance + view.bounds.midX)) }
        let animation = CAKeyframeAnimation(keyPath: "position.x")
        animation.repeatCount = 1
        animation.duration = bounceDuration
        animation.fillMode = .forwards
        animation.values = values
        animation.isRemovedOnCompletion = true
        animation.autoreverses = false
        return animation
    }

    func animationDuration(forAnimationDistance distance: CGFloat) -> TimeInterval {
        max(TimeInterval(distance / animationVelocity), MMDrawerDefaults.minimumAnimationDuration)
    }

    func finishAnimationForPanGesture(withXVelocity xVelocity: CGFloat, completion: ((Bool) -> Void)?) {
        var currentOriginX = centerContainerFrame.minX
        let animationVelocity = max(abs(xVelocity), panVelocityXAnimationThreshold * 2)

        if openSide == .left {
            let midPoint = maximumLeftDrawerWidth / 2
            if xVelocity > panVelocityXAnimationThreshold {
                self.open(.left, animated: true, velocity: animationVelocity, animationOptions: .curveEaseOut, completion: completion)
            } else if xVelocity < -panVelocityXAnimationThreshold {
                closeDrawer(animated: true, velocity: animationVelocity, animationOptions: .curveEaseOut, completion: completion)
            } else if currentOriginX < midPoint {
                closeDrawer(animated: true, completion: completion)
            } else {
                self.open(.left, animated: true, completion: completion)
            }
        } else if openSide == .right {
            currentOriginX = centerContainerFrame.maxX
            let midPoint = (childControllerContainerView.bounds.width - maximumRightDrawerWidth) + (maximumRightDrawerWidth / 2)
            if xVelocity > panVelocityXAnimationThreshold {
                closeDrawer(animated: true, velocity: animationVelocity, animationOptions: .curveEaseOut, completion: completion)
            } else if xVelocity < -panVelocityXAnimationThreshold {
                self.open(.right, animated: true, velocity: animationVelocity, animationOptions: .curveEaseOut, completion: completion)
            } else if currentOriginX > midPoint {
                closeDrawer(animated: true, completion: completion)
            } else {
                self.open(.right, animated: true, completion: completion)
            }
        } else {
            completion?(false)
        }
    }

    func updateDrawerVisualState(for drawerSide: MMDrawerSide, percentVisible: CGFloat) {
        if let drawerVisualState {
            drawerVisualState(self, drawerSide, percentVisible)
        } else if shouldStretchDrawer {
            applyOvershootScaleTransform(for: drawerSide, percentVisible: percentVisible)
        }
    }

    func applyOvershootScaleTransform(for drawerSide: MMDrawerSide, percentVisible: CGFloat) {
        guard percentVisible >= 1 else { return }
        var transform = CATransform3DIdentity
        let sideDrawerViewController = sideDrawerViewController(for: drawerSide)
        if drawerSide == .left {
            transform = CATransform3DMakeScale(percentVisible, 1, 1)
            transform = CATransform3DTranslate(transform, maximumLeftDrawerWidth * (percentVisible - 1) / 2, 0, 0)
        } else if drawerSide == .right {
            transform = CATransform3DMakeScale(percentVisible, 1, 1)
            transform = CATransform3DTranslate(transform, -maximumRightDrawerWidth * (percentVisible - 1) / 2, 0, 0)
        }
        sideDrawerViewController?.view.layer.transform = transform
    }

    func resetDrawerVisualState(for drawerSide: MMDrawerSide) {
        guard let sideDrawerViewController = sideDrawerViewController(for: drawerSide) else { return }
        sideDrawerViewController.view.layer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        sideDrawerViewController.view.layer.transform = CATransform3DIdentity
        sideDrawerViewController.view.alpha = 1
    }

    func roundedOriginX(forDrawerConstraints originX: CGFloat) -> CGFloat {
        if originX < -maximumRightDrawerWidth {
            if shouldStretchDrawer && rightDrawerViewController != nil {
                let maxOvershoot = (centerContainerFrame.width - maximumRightDrawerWidth) * MMDrawerDefaults.overshootPercentage
                return Self.originX(forDrawerOrigin: originX, targetOriginOffset: -maximumRightDrawerWidth, maxOvershoot: maxOvershoot)
            }
            return -maximumRightDrawerWidth
        } else if originX > maximumLeftDrawerWidth {
            if shouldStretchDrawer && leftDrawerViewController != nil {
                let maxOvershoot = (centerContainerFrame.width - maximumLeftDrawerWidth) * MMDrawerDefaults.overshootPercentage
                return Self.originX(forDrawerOrigin: originX, targetOriginOffset: maximumLeftDrawerWidth, maxOvershoot: maxOvershoot)
            }
            return maximumLeftDrawerWidth
        }
        return originX
    }

    /// Origin of the center while it is stretched past the drawer width: linear first, then slows down.
    static func originX(forDrawerOrigin originX: CGFloat, targetOriginOffset targetOffset: CGFloat, maxOvershoot: CGFloat) -> CGFloat {
        let delta = abs(originX - targetOffset)
        let nonLinearRange = maxOvershoot * MMDrawerDefaults.overshootLinearRangePercentage
        let nonLinearScalingDelta = delta - nonLinearRange
        let overshoot = nonLinearRange + nonLinearScalingDelta * nonLinearRange /
            sqrt(pow(nonLinearScalingDelta, 2) + overshootCurveConstant)

        if delta < nonLinearRange {
            return originX
        } else if targetOffset < 0 {
            return targetOffset - overshoot.rounded()
        } else {
            return targetOffset + overshoot.rounded()
        }
    }
}
