// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

final class SideDrawerTableViewCell: TableViewCell {
    private enum Style {
        static let backgroundColor = UIColor(red: 122.0 / 255.0, green: 126.0 / 255.0, blue: 128.0 / 255.0, alpha: 1.0)
        static let textColor = UIColor(red: 230.0 / 255.0, green: 236.0 / 255.0, blue: 242.0 / 255.0, alpha: 1.0)
    }

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryCheckmarkColor = .white

        let background = UIView(frame: bounds)
        background.autoresizingMask = [.flexibleHeight, .flexibleWidth]
        background.backgroundColor = Style.backgroundColor
        backgroundView = background

        textLabel?.backgroundColor = .clear
        textLabel?.textColor = Style.textColor
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func updateContentForNewContentSize() {
        textLabel?.font = UIFont.preferredFont(forTextStyle: .body)
    }
}
