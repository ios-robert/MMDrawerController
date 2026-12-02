// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// A path step with points given as fractions of the drawing frame (PaintCode output of the original sample).
enum RelativePathStep {
    case move(CGFloat, CGFloat)
    case line(CGFloat, CGFloat)
    case curve(to: (CGFloat, CGFloat), control1: (CGFloat, CGFloat), control2: (CGFloat, CGFloat))
    case close

    static func path(_ steps: [RelativePathStep], in frame: CGRect) -> UIBezierPath {
        func point(_ fraction: (CGFloat, CGFloat)) -> CGPoint {
            CGPoint(x: frame.minX + fraction.0 * frame.width, y: frame.minY + fraction.1 * frame.height)
        }
        let path = UIBezierPath()
        for step in steps {
            switch step {
            case let .move(x, y): path.move(to: point((x, y)))
            case let .line(x, y): path.addLine(to: point((x, y)))
            case let .curve(to, control1, control2):
                path.addCurve(to: point(to), controlPoint1: point(control1), controlPoint2: point(control2))
            case .close: path.close()
            }
        }
        return path
    }
}

private final class DisclosureIndicator: UIView {
    private static let chevron: [RelativePathStep] = [
        .move(0.22000, 0.01667),
        .line(0.98000, 0.48333),
        .line(0.22000, 0.98333),
        .line(0.02000, 0.81667),
        .line(0.54000, 0.48333),
        .line(0.02000, 0.15000),
        .line(0.22000, 0.01667),
        .close,
    ]

    var color: UIColor = .white

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func draw(_ rect: CGRect) {
        color.setFill()
        RelativePathStep.path(Self.chevron, in: bounds).fill()
    }
}

private final class CustomCheckmark: UIControl {
    private static let checkMark: [RelativePathStep] = [
        .move(0.07087, 0.48855),
        .line(0.12500, 0.45284),
        .curve(to: (0.21038, 0.47898), control1: (0.15489, 0.43312), control2: (0.19312, 0.44482)),
        .line(0.51450, 0.79528),
        .curve(to: (0.49163, 0.89286), control1: (0.53176, 0.82945), control2: (0.52152, 0.87313)),
        .line(0.38337, 0.96429),
        .curve(to: (0.29800, 0.93814), control1: (0.35348, 0.98401), control2: (0.31526, 0.97230)),
        .line(0.04800, 0.58613),
        .curve(to: (0.07087, 0.48855), control1: (0.03074, 0.55196), control2: (0.04098, 0.50828)),
        .close,
        .move(0.92048, 0.00641),
        .line(0.93750, 0.02427),
        .curve(to: (0.96038, 0.12184), control1: (0.96739, 0.04399), control2: (0.97764, 0.08768)),
        .line(0.51450, 0.93814),
        .curve(to: (0.42913, 0.96429), control1: (0.49724, 0.97230), control2: (0.45902, 0.98401)),
        .line(0.32087, 0.89286),
        .curve(to: (0.29800, 0.79528), control1: (0.29098, 0.87313), control2: (0.28074, 0.82945)),
        .line(0.83511, 0.03255),
        .curve(to: (0.92048, 0.00641), control1: (0.85237, -0.00161), control2: (0.89059, -0.01331)),
        .close,
        .move(0.37500, 0.78572),
        .line(0.43750, 0.78572),
        .curve(to: (0.50000, 0.85714), control1: (0.47202, 0.78572), control2: (0.50000, 0.81769)),
        .line(0.50000, 0.92857),
        .curve(to: (0.43750, 1.00000), control1: (0.50000, 0.96802), control2: (0.47202, 1.00000)),
        .line(0.37500, 1.00000),
        .curve(to: (0.31250, 0.92857), control1: (0.34048, 1.00000), control2: (0.31250, 0.96802)),
        .line(0.31250, 0.85714),
        .curve(to: (0.37500, 0.78572), control1: (0.31250, 0.81769), control2: (0.34048, 0.78572)),
        .close,
    ]

    var color: UIColor = .white

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override var isSelected: Bool {
        didSet { setNeedsDisplay() }
    }

    override func draw(_ rect: CGRect) {
        color.setFill()
        RelativePathStep.path(Self.checkMark, in: bounds).fill()
    }
}

/// Table view cell with the custom checkmark and disclosure indicator of the sample.
class TableViewCell: UITableViewCell {
    private static let checkmarkSize = CGSize(width: 15, height: 15)
    private static let disclosureIndicatorSize = CGSize(width: 10, height: 14)

    var accessoryCheckmarkColor: UIColor = .white
    var disclosureIndicatorColor: UIColor = .white

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        updateContentForNewContentSize()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override var accessoryType: UITableViewCell.AccessoryType {
        didSet {
            switch accessoryType {
            case .checkmark:
                let checkmark = CustomCheckmark(frame: CGRect(origin: .zero, size: Self.checkmarkSize))
                checkmark.color = accessoryCheckmarkColor
                accessoryView = checkmark
            case .disclosureIndicator:
                let indicator = DisclosureIndicator(frame: CGRect(origin: .zero, size: Self.disclosureIndicatorSize))
                indicator.color = disclosureIndicatorColor
                accessoryView = indicator
            default:
                accessoryView = nil
            }
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        updateContentForNewContentSize()
    }

    /// Subclasses update their fonts for the current content size category.
    func updateContentForNewContentSize() {}
}
