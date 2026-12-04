// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// The side of a drawer.
@objc public enum MMDrawerSide: Int {
    case none = 0
    case left = 1
    case right = 2
}

/// How a user is allowed to open a drawer using gestures. An empty set matches `MMOpenDrawerGestureModeNone`.
public struct MMOpenDrawerGestureMode: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let panningNavigationBar = MMOpenDrawerGestureMode(rawValue: 1 << 1)
    public static let panningCenterView = MMOpenDrawerGestureMode(rawValue: 1 << 2)
    public static let bezelPanningCenterView = MMOpenDrawerGestureMode(rawValue: 1 << 3)
    public static let custom = MMOpenDrawerGestureMode(rawValue: 1 << 4)
    public static let all: MMOpenDrawerGestureMode = [.panningNavigationBar, .panningCenterView, .bezelPanningCenterView, .custom]
}

/// How a user is allowed to close a drawer. An empty set matches `MMCloseDrawerGestureModeNone`.
public struct MMCloseDrawerGestureMode: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let panningNavigationBar = MMCloseDrawerGestureMode(rawValue: 1 << 1)
    public static let panningCenterView = MMCloseDrawerGestureMode(rawValue: 1 << 2)
    public static let bezelPanningCenterView = MMCloseDrawerGestureMode(rawValue: 1 << 3)
    public static let tapNavigationBar = MMCloseDrawerGestureMode(rawValue: 1 << 4)
    public static let tapCenterView = MMCloseDrawerGestureMode(rawValue: 1 << 5)
    public static let panningDrawerView = MMCloseDrawerGestureMode(rawValue: 1 << 6)
    public static let custom = MMCloseDrawerGestureMode(rawValue: 1 << 7)
    public static let all: MMCloseDrawerGestureMode = [.panningNavigationBar, .panningCenterView, .bezelPanningCenterView,
                                                       .tapNavigationBar, .tapCenterView, .panningDrawerView, .custom]
}

/// How the user can interact with the center view controller while a drawer is open.
@objc public enum MMDrawerOpenCenterInteractionMode: Int {
    case none = 0
    case full = 1
    case navigationBarOnly = 2
}

/// Block that updates the drawer visual state for a given visible percentage.
public typealias MMDrawerControllerDrawerVisualStateBlock = (MMDrawerController?, MMDrawerSide, CGFloat) -> Void

/// Default values and constants of the drawer controller.
enum MMDrawerDefaults {
    static let width: CGFloat = 280
    static let animationVelocity: CGFloat = 840
    static let fullAnimationDelay: TimeInterval = 0.10
    static let bounceDistance: CGFloat = 50
    static let bounceAnimationDuration: TimeInterval = 0.2
    static let secondBounceDistancePercentage: CGFloat = 0.25
    static let shadowRadius: CGFloat = 10
    static let shadowOpacity: CGFloat = 0.8
    static let shadowOffset = CGSize(width: 0, height: -3)
    static let minimumAnimationDuration: TimeInterval = 0.15
    static let bezelRange: CGFloat = 20
    static let panVelocityXAnimationThreshold: CGFloat = 200
    /// Percentage of the drawer width at which overshoot starts to slow down.
    static let overshootLinearRangePercentage: CGFloat = 0.75
    /// Percentage of the drawer width the center may overshoot.
    static let overshootPercentage: CGFloat = 0.1
    /// Status bar height used by the status bar background view when the real height is not known
    /// (no window scene and no top safe area inset).
    static let fallbackStatusBarHeight: CGFloat = 20

    static let restorationLeftDrawerKey = "MMDrawerLeftDrawer"
    static let restorationRightDrawerKey = "MMDrawerRightDrawer"
    static let restorationCenterKey = "MMDrawerCenter"
    static let restorationOpenSideKey = "MMDrawerOpenSide"
}
