// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// A `UIBarButtonItem` with the default hamburger-menu image.
///
/// The item shows a drawn 26x26 hamburger image in the plain style. The custom
/// menu button view of iOS 6 is not reachable on iOS 15, so the deprecated color methods
/// keep their signatures but have no effect, for source compatibility.
@objc(MMDrawerBarButtonItem)
open class MMDrawerBarButtonItem: UIBarButtonItem {
    private enum Icon {
        static let side: CGFloat = 26
        static let barWidth: CGFloat = 16
        static let barHeight: CGFloat = 1
        static let horizontalPosition: CGFloat = 0.5
        static let barVerticalPositions: [CGFloat] = [0.72, 0.48, 0.24]
        static let roundingOffset: CGFloat = 0.5
        static let fillColor = UIColor.white
    }

    /// The image is drawn once and shared by every item.
    private static let drawerButtonItemImage: UIImage = {
        let frame = CGRect(x: 0, y: 0, width: Icon.side, height: Icon.side)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        return UIGraphicsImageRenderer(size: frame.size, format: format).image { _ in
            Icon.fillColor.setFill()
            let originX = frame.minX + floor((frame.width - Icon.barWidth) * Icon.horizontalPosition + Icon.roundingOffset)
            for position in Icon.barVerticalPositions {
                let originY = frame.minY + floor((frame.height - Icon.barHeight) * position + Icon.roundingOffset)
                UIBezierPath(rect: CGRect(x: originX, y: originY, width: Icon.barWidth, height: Icon.barHeight)).fill()
            }
        }
    }()

    /// Creates a borderless item that sends `action` to `target` when it is pressed.
    @objc(initWithTarget:action:)
    public init!(target: Any!, action: Selector!) {
        super.init()
        image = Self.drawerButtonItemImage
        style = .plain
        self.target = target.map { $0 as AnyObject }
        self.action = action
    }

    public override init() {
        super.init()
    }

    /// Reads the target and action from the archive and builds a new drawer item.
    public required convenience init?(coder: NSCoder) {
        let archivedItem = UIBarButtonItem(coder: coder)
        self.init(target: archivedItem?.target, action: archivedItem?.action)
    }

    @available(*, deprecated, message: "Use tintColor instead")
    @objc(menuButtonColorForState:)
    open func menuButtonColor(for state: UIControl.State) -> UIColor! {
        nil
    }

    @available(*, deprecated, message: "Use tintColor instead")
    @objc(setMenuButtonColor:forState:)
    open func setMenuButtonColor(_ color: UIColor!, for state: UIControl.State) {}

    @available(*, deprecated, message: "Shadow is no longer supported")
    @objc(shadowColorForState:)
    open func shadowColor(for state: UIControl.State) -> UIColor! {
        nil
    }

    @available(*, deprecated, message: "Shadow is no longer supported")
    @objc(setShadowColor:forState:)
    open func setShadowColor(_ color: UIColor!, for state: UIControl.State) {}
}
