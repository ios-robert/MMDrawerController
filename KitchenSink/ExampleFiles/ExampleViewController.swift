// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import UIKit

/// Base view controller of the sample. Forwards content size category changes to subclasses.
class ExampleViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(contentSizeDidChangeNotification(_:)),
                                               name: UIContentSizeCategory.didChangeNotification,
                                               object: nil)
    }

    @objc private func contentSizeDidChangeNotification(_ notification: Notification) {
        contentSizeDidChange(notification.userInfo?[UIContentSizeCategory.newValueUserInfoKey] as? String)
    }

    /// Implement in a subclass.
    func contentSizeDidChange(_ size: String?) {}
}
