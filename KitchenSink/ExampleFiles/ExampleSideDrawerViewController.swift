// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

enum DrawerSection: Int, CaseIterable {
    case viewSelection
    case drawerWidth
    case shadowToggle
    case openDrawerGestures
    case closeDrawerGestures
    case centerHiddenInteraction
    case stretchDrawer
}

/// Base class of the left and right drawers of the sample. Subclasses fill the drawer width section.
class ExampleSideDrawerViewController: ExampleViewController, UITableViewDataSource, UITableViewDelegate {
    private enum Style {
        static let tableBackgroundColor = UIColor(red: 110.0 / 255.0, green: 113.0 / 255.0, blue: 115.0 / 255.0, alpha: 1.0)
        static let viewBackgroundColor = UIColor(red: 66.0 / 255.0, green: 69.0 / 255.0, blue: 71.0 / 255.0, alpha: 1.0)
        static let barColor = UIColor(red: 161.0 / 255.0, green: 164.0 / 255.0, blue: 166.0 / 255.0, alpha: 1.0)
        static let titleColor = UIColor(red: 55.0 / 255.0, green: 70.0 / 255.0, blue: 77.0 / 255.0, alpha: 1.0)
        static let headerHeight: CGFloat = 56.0
        static let rowHeight: CGFloat = 40.0
        static let footerHeight: CGFloat = 0.0
        static let cellIdentifier = "Cell"
    }

    private struct GestureRow<Mode> {
        let title: String
        let mode: Mode
    }

    private static let viewSelectionTitles = ["Quick View Change", "Full View Change"]
    private static let openGestureRows: [GestureRow<MMOpenDrawerGestureMode>] = [
        GestureRow(title: "Pan Nav Bar", mode: .panningNavigationBar),
        GestureRow(title: "Pan Center View", mode: .panningCenterView),
        GestureRow(title: "Bezel Pan Center View", mode: .bezelPanningCenterView),
    ]
    private static let closeGestureRows: [GestureRow<MMCloseDrawerGestureMode>] = [
        GestureRow(title: "Pan Nav Bar", mode: .panningNavigationBar),
        GestureRow(title: "Pan Center View", mode: .panningCenterView),
        GestureRow(title: "Bezel Pan Center View", mode: .bezelPanningCenterView),
        GestureRow(title: "Tap Nav Bar", mode: .tapNavigationBar),
        GestureRow(title: "Tap Center View", mode: .tapCenterView),
        GestureRow(title: "Pan Drawer View", mode: .panningDrawerView),
    ]
    private static let interactionRows: [(title: String, mode: MMDrawerOpenCenterInteractionMode)] = [
        ("None", .none),
        ("Full", .full),
        ("Nav Bar Only", .navigationBarOnly),
    ]
    private static let singleRowCount = 1
    /// Even rows of the view selection section replace the center with the close animation.
    private static let viewSelectionRowModulo = 2

    private(set) var tableView: UITableView!
    let drawerWidths: [CGFloat] = [160, 200, 240, 280, 320]

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView = UITableView(frame: view.bounds, style: .grouped)
        tableView.delegate = self
        tableView.dataSource = self
        view.addSubview(tableView)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.backgroundColor = Style.tableBackgroundColor
        tableView.separatorStyle = .none

        view.backgroundColor = Style.viewBackgroundColor
        navigationController?.navigationBar.barTintColor = Style.barColor
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: Style.titleColor]
        view.backgroundColor = .clear
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Every section except the last one.
        tableView.reloadSections(IndexSet(integersIn: 0..<(tableView.numberOfSections - 1)), with: .none)
    }

    override func contentSizeDidChange(_ size: String?) {
        tableView.reloadData()
    }

    // MARK: - Table view data source

    func numberOfSections(in tableView: UITableView) -> Int {
        DrawerSection.allCases.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch DrawerSection(rawValue: section) {
        case .viewSelection: return Self.viewSelectionTitles.count
        case .drawerWidth: return drawerWidths.count
        case .shadowToggle: return Self.singleRowCount
        case .openDrawerGestures: return Self.openGestureRows.count
        case .closeDrawerGestures: return Self.closeGestureRows.count
        case .centerHiddenInteraction: return Self.interactionRows.count
        case .stretchDrawer: return Self.singleRowCount
        case nil: return 0
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Style.cellIdentifier) ?? {
            let newCell = SideDrawerTableViewCell(style: .default, reuseIdentifier: Style.cellIdentifier)
            newCell.selectionStyle = .blue
            return newCell
        }()

        let drawer = mm_drawerController
        switch DrawerSection(rawValue: indexPath.section) {
        case .viewSelection:
            cell.textLabel?.text = Self.viewSelectionTitles[indexPath.row]
            cell.accessoryType = .disclosureIndicator
        case .drawerWidth:
            break // Implemented in a subclass.
        case .shadowToggle:
            cell.textLabel?.text = "Show Shadow"
            cell.accessoryType = drawer?.showsShadow == true ? .checkmark : .none
        case .openDrawerGestures:
            let row = Self.openGestureRows[indexPath.row]
            cell.textLabel?.text = row.title
            cell.accessoryType = drawer?.openDrawerGestureModeMask.contains(row.mode) == true ? .checkmark : .none
        case .closeDrawerGestures:
            let row = Self.closeGestureRows[indexPath.row]
            cell.textLabel?.text = row.title
            cell.accessoryType = drawer?.closeDrawerGestureModeMask.contains(row.mode) == true ? .checkmark : .none
        case .centerHiddenInteraction:
            cell.selectionStyle = .blue
            let row = Self.interactionRows[indexPath.row]
            cell.textLabel?.text = row.title
            cell.accessoryType = drawer?.centerHiddenInteractionMode == row.mode ? .checkmark : .none
        case .stretchDrawer:
            cell.textLabel?.text = "Stretch Drawer"
            cell.accessoryType = drawer?.shouldStretchDrawer == true ? .checkmark : .none
        case nil:
            break
        }
        return cell
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch DrawerSection(rawValue: section) {
        case .viewSelection: return "New Center View"
        case .drawerWidth: return "Drawer Width"
        case .shadowToggle: return "Shadow"
        case .openDrawerGestures: return "Drawer Open Gestures"
        case .closeDrawerGestures: return "Drawer Close Gestures"
        case .centerHiddenInteraction: return "Open Center Interaction Mode"
        case .stretchDrawer: return "Strech Drawer"
        case nil: return nil
        }
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let headerView = SideDrawerSectionHeaderView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: Style.headerHeight))
        headerView.autoresizingMask = [.flexibleHeight, .flexibleWidth]
        headerView.title = self.tableView(tableView, titleForHeaderInSection: section)
        return headerView
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        Style.headerHeight
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        Style.rowHeight
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        Style.footerHeight
    }

    // MARK: - Table view delegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let drawer = mm_drawerController else { return }
        switch DrawerSection(rawValue: indexPath.section) {
        case .viewSelection:
            let navigation = NavigationController(rootViewController: ExampleCenterTableViewController())
            if indexPath.row % Self.viewSelectionRowModulo == 0 {
                drawer.setCenterView(navigation, withCloseAnimation: true, completion: nil)
            } else {
                drawer.setCenterView(navigation, withFullCloseAnimation: true, completion: nil)
            }
        case .drawerWidth:
            break // Implemented in a subclass.
        case .shadowToggle:
            drawer.showsShadow.toggle()
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        case .openDrawerGestures:
            drawer.openDrawerGestureModeMask.formSymmetricDifference(Self.openGestureRows[indexPath.row].mode)
            tableView.reloadRows(at: [indexPath], with: .none)
        case .closeDrawerGestures:
            drawer.closeDrawerGestureModeMask.formSymmetricDifference(Self.closeGestureRows[indexPath.row].mode)
            tableView.reloadRows(at: [indexPath], with: .none)
        case .centerHiddenInteraction:
            drawer.centerHiddenInteractionMode = Self.interactionRows[indexPath.row].mode
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        case .stretchDrawer:
            drawer.shouldStretchDrawer.toggle()
            tableView.reloadRows(at: [indexPath], with: .none)
        case nil:
            break
        }
        tableView.selectRow(at: indexPath, animated: false, scrollPosition: .none)
        tableView.deselectRow(at: indexPath, animated: true)
    }

    // MARK: - Drawer width helpers for subclasses

    func configureDrawerWidthCell(_ cell: UITableViewCell, at indexPath: IndexPath, currentWidth: CGFloat) {
        let width = drawerWidths[indexPath.row]
        cell.accessoryType = currentWidth == width ? .checkmark : .none
        cell.textLabel?.text = "Width \(Int(width))"
    }

    func reloadAfterDrawerWidthChange(at indexPath: IndexPath, in tableView: UITableView) {
        tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        tableView.selectRow(at: indexPath, animated: false, scrollPosition: .none)
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
