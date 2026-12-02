// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

final class CenterTableViewCell: TableViewCell {
    private static let checkmarkColor = UIColor(red: 13.0 / 255.0, green: 88.0 / 255.0, blue: 161.0 / 255.0, alpha: 1.0)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryCheckmarkColor = Self.checkmarkColor
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func updateContentForNewContentSize() {
        textLabel?.font = UIFont.preferredFont(forTextStyle: .body)
    }
}
