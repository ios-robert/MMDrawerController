// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

final class ExampleCenterTableViewController: ExampleViewController, UITableViewDataSource, UITableViewDelegate {
    private enum Section: Int, CaseIterable {
        case leftViewState
        case leftDrawerAnimation
        case rightViewState
        case rightDrawerAnimation

        var title: String {
            switch self {
            case .leftDrawerAnimation: return "Left Drawer Animation"
            case .rightDrawerAnimation: return "Right Drawer Animation"
            case .leftViewState: return "Left Drawer"
            case .rightViewState: return "Right Drawer"
            }
        }
    }

    private enum Constants {
        static let restorationIdentifier = "MMExampleCenterControllerRestorationKey"
        static let cellIdentifier = "Cell"
        static let enabledTitle = "Enabled"
        static let viewStateRowCount = 1
        static let doubleTapCount = 2
        static let twoFingerTouchCount = 2
        static let navigationTitle = "MMDrawerController"
        static let navigationCornerRadius: CGFloat = 10.0
        static let barColor = UIColor(red: 247.0 / 255.0, green: 249.0 / 255.0, blue: 250.0 / 255.0, alpha: 1.0)
        static let tableBackgroundColor = UIColor(red: 208.0 / 255.0, green: 208.0 / 255.0, blue: 208.0 / 255.0, alpha: 1.0)
        static let selectedColor = UIColor(red: 1.0 / 255.0, green: 15.0 / 255.0, blue: 25.0 / 255.0, alpha: 1.0)
        static let unselectedColor = UIColor(red: 79.0 / 255.0, green: 93.0 / 255.0, blue: 102.0 / 255.0, alpha: 1.0)
    }

    private(set) var tableView: UITableView!

    init() {
        super.init(nibName: nil, bundle: nil)
        restorationIdentifier = Constants.restorationIdentifier
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView = UITableView(frame: view.bounds, style: .grouped)
        tableView.delegate = self
        tableView.dataSource = self
        view.addSubview(tableView)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTap(_:)))
        doubleTap.numberOfTapsRequired = Constants.doubleTapCount
        view.addGestureRecognizer(doubleTap)

        let twoFingerDoubleTap = UITapGestureRecognizer(target: self, action: #selector(twoFingerDoubleTap(_:)))
        twoFingerDoubleTap.numberOfTapsRequired = Constants.doubleTapCount
        twoFingerDoubleTap.numberOfTouchesRequired = Constants.twoFingerTouchCount
        view.addGestureRecognizer(twoFingerDoubleTap)

        setupLeftMenuButton()
        setupRightMenuButton()

        navigationController?.navigationBar.barTintColor = Constants.barColor

        navigationItem.title = Constants.navigationTitle
        navigationController?.view.layer.cornerRadius = Constants.navigationCornerRadius

        let backView = UIView()
        backView.backgroundColor = Constants.tableBackgroundColor
        tableView.backgroundView = backView
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        NSLog("Center will appear")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        NSLog("Center did appear")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        NSLog("Center will disappear")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        NSLog("Center did disappear")
    }

    private func setupLeftMenuButton() {
        let leftDrawerButton = MMDrawerBarButtonItem(target: self, action: #selector(leftDrawerButtonPress(_:)))
        navigationItem.setLeftBarButton(leftDrawerButton, animated: true)
    }

    private func setupRightMenuButton() {
        let rightDrawerButton = MMDrawerBarButtonItem(target: self, action: #selector(rightDrawerButtonPress(_:)))
        navigationItem.setRightBarButton(rightDrawerButton, animated: true)
    }

    override func contentSizeDidChange(_ size: String?) {
        tableView.reloadData()
    }

    // MARK: - Table view data source

    func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section) {
        case .leftDrawerAnimation, .rightDrawerAnimation:
            return DrawerAnimationType.allCases.count
        case .leftViewState, .rightViewState:
            return Constants.viewStateRowCount
        case nil:
            return 0
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Constants.cellIdentifier)
            ?? makeCell()

        switch Section(rawValue: indexPath.section) {
        case .leftDrawerAnimation, .rightDrawerAnimation:
            let manager = ExampleDrawerVisualStateManager.shared
            let animationTypeForSection = indexPath.section == Section.leftDrawerAnimation.rawValue
                ? manager.leftDrawerAnimationType
                : manager.rightDrawerAnimationType
            setChecked(animationTypeForSection.rawValue == indexPath.row, on: cell)
            cell.textLabel?.text = DrawerAnimationType(rawValue: indexPath.row)?.title
        case .leftViewState:
            cell.textLabel?.text = Constants.enabledTitle
            setChecked(mm_drawerController?.leftDrawerViewController != nil, on: cell)
        case .rightViewState:
            cell.textLabel?.text = Constants.enabledTitle
            setChecked(mm_drawerController?.rightDrawerViewController != nil, on: cell)
        case nil:
            break
        }
        return cell
    }

    private func makeCell() -> UITableViewCell {
        let cell = CenterTableViewCell(style: .default, reuseIdentifier: Constants.cellIdentifier)
        cell.selectionStyle = .gray
        return cell
    }

    private func setChecked(_ checked: Bool, on cell: UITableViewCell) {
        cell.accessoryType = checked ? .checkmark : .none
        cell.textLabel?.textColor = checked ? Constants.selectedColor : Constants.unselectedColor
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        Section(rawValue: section)?.title
    }

    // MARK: - Table view delegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        switch Section(rawValue: indexPath.section) {
        case .leftDrawerAnimation, .rightDrawerAnimation:
            if let animationType = DrawerAnimationType(rawValue: indexPath.row) {
                if indexPath.section == Section.leftDrawerAnimation.rawValue {
                    ExampleDrawerVisualStateManager.shared.leftDrawerAnimationType = animationType
                } else {
                    ExampleDrawerVisualStateManager.shared.rightDrawerAnimationType = animationType
                }
            }
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
            flashSelection(of: indexPath, in: tableView)
        case .leftViewState, .rightViewState:
            let drawerSide: MMDrawerSide = indexPath.section == Section.leftViewState.rawValue ? .left : .right
            let sideDrawerViewController = drawerSide == .left
                ? mm_drawerController?.leftDrawerViewController
                : mm_drawerController?.rightDrawerViewController
            if sideDrawerViewController != nil {
                mm_drawerController?.closeDrawer(animated: true) { [weak self] _ in
                    guard let self else { return }
                    if drawerSide == .left {
                        self.mm_drawerController?.leftDrawerViewController = nil
                        self.navigationItem.setLeftBarButtonItems(nil, animated: true)
                    } else {
                        self.mm_drawerController?.rightDrawerViewController = nil
                        self.navigationItem.setRightBarButton(nil, animated: true)
                    }
                    tableView.reloadRows(at: [indexPath], with: .none)
                    self.flashSelection(of: indexPath, in: tableView)
                }
            } else {
                if drawerSide == .left {
                    mm_drawerController?.leftDrawerViewController =
                        NavigationController(rootViewController: ExampleLeftSideDrawerViewController())
                    setupLeftMenuButton()
                } else {
                    mm_drawerController?.rightDrawerViewController =
                        NavigationController(rootViewController: ExampleRightSideDrawerViewController())
                    setupRightMenuButton()
                }
                tableView.reloadRows(at: [indexPath], with: .none)
                flashSelection(of: indexPath, in: tableView)
            }
        case nil:
            break
        }
    }

    private func flashSelection(of indexPath: IndexPath, in tableView: UITableView) {
        tableView.selectRow(at: indexPath, animated: false, scrollPosition: .none)
        tableView.deselectRow(at: indexPath, animated: true)
    }

    // MARK: - Button Handlers

    @objc private func leftDrawerButtonPress(_ sender: Any?) {
        mm_drawerController?.toggle(.left, animated: true, completion: nil)
    }

    @objc private func rightDrawerButtonPress(_ sender: Any?) {
        mm_drawerController?.toggle(.right, animated: true, completion: nil)
    }

    @objc private func doubleTap(_ gesture: UITapGestureRecognizer) {
        mm_drawerController?.bouncePreview(for: .left, completion: nil)
    }

    @objc private func twoFingerDoubleTap(_ gesture: UITapGestureRecognizer) {
        mm_drawerController?.bouncePreview(for: .right, completion: nil)
    }
}
