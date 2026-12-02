// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

final class ExampleRightSideDrawerViewController: ExampleSideDrawerViewController {
    private enum Constants {
        static let restorationIdentifier = "MMExampleRightSideDrawerController"
        static let title = "Right Drawer"
        static let drawerWidthHeader = "Right Drawer Width"
    }

    init() {
        super.init(nibName: nil, bundle: nil)
        restorationIdentifier = Constants.restorationIdentifier
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        NSLog("Right will appear")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        NSLog("Right did appear")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        NSLog("Right will disappear")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        NSLog("Right did disappear")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Constants.title
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == DrawerSection.drawerWidth.rawValue {
            return Constants.drawerWidthHeader
        }
        return super.tableView(tableView, titleForHeaderInSection: section)
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = super.tableView(tableView, cellForRowAt: indexPath)
        if indexPath.section == DrawerSection.drawerWidth.rawValue {
            configureDrawerWidthCell(cell, at: indexPath, currentWidth: mm_drawerController?.maximumRightDrawerWidth ?? 0)
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard indexPath.section == DrawerSection.drawerWidth.rawValue else {
            super.tableView(tableView, didSelectRowAt: indexPath)
            return
        }
        mm_drawerController?.setMaximumRightDrawerWidth(drawerWidths[indexPath.row], animated: true) { [weak self] _ in
            self?.reloadAfterDrawerWidthChange(at: indexPath, in: tableView)
        }
    }
}
