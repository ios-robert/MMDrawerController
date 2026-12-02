// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

final class SideDrawerSectionHeaderView: UIView {
    private enum Style {
        static let backgroundColor = UIColor(red: 110.0 / 255.0, green: 113.0 / 255.0, blue: 115.0 / 255.0, alpha: 1.0)
        static let textColor = UIColor(red: 203.0 / 255.0, green: 206.0 / 255.0, blue: 209.0 / 255.0, alpha: 1.0)
        static let lineColor = UIColor(red: 94.0 / 255.0, green: 97.0 / 255.0, blue: 99.0 / 255.0, alpha: 1.0)
        static let lineWidth: CGFloat = 1.0
        static let labelLeading: CGFloat = 15
        static let labelBottomOffset: CGFloat = 28
        static let labelHeight: CGFloat = 22
    }

    private let label: UILabel

    var title: String? {
        didSet { label.text = title?.uppercased() }
    }

    override init(frame: CGRect) {
        label = UILabel(frame: CGRect(x: Style.labelLeading,
                                      y: frame.height - Style.labelBottomOffset,
                                      width: frame.width - Style.labelLeading * 2,
                                      height: Style.labelHeight))
        super.init(frame: frame)
        backgroundColor = Style.backgroundColor
        label.font = UIFont.preferredFont(forTextStyle: .caption1)
        label.backgroundColor = .clear
        label.textColor = Style.textColor
        label.autoresizingMask = [.flexibleWidth, .flexibleTopMargin]
        addSubview(label)
        clipsToBounds = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let lineY = bounds.maxY - Style.lineWidth / 2
        context.setStrokeColor(Style.lineColor.cgColor)
        context.setLineWidth(Style.lineWidth)
        context.move(to: CGPoint(x: bounds.minX, y: lineY))
        context.addLine(to: CGPoint(x: bounds.maxX, y: lineY))
        context.strokePath()
    }
}
