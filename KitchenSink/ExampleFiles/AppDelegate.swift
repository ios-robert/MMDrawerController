// Copyright (c) 2026 Robert Hoang
// Licensed under the MIT License. See LICENSE in the project root.

import MMDrawerController
import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    /// Restoration identifiers of the sample view controllers.
    private enum RestorationKey {
        static let drawer = "MMDrawer"
        static let centerNavigation = "MMExampleCenterNavigationControllerRestorationKey"
        static let rightNavigation = "MMExampleRightNavigationControllerRestorationKey"
        static let leftNavigation = "MMExampleLeftNavigationControllerRestorationKey"
        static let leftSideDrawer = "MMExampleLeftSideDrawerController"
        static let rightSideDrawer = "MMExampleRightSideDrawerController"
    }

    private enum Style {
        static let maximumRightDrawerWidth: CGFloat = 200.0
        static let tintColor = UIColor(red: 29.0 / 255.0, green: 173.0 / 255.0, blue: 234.0 / 255.0, alpha: 1.0)
    }

    var window: UIWindow?
    private var drawerController: MMDrawerController!

    func application(_ application: UIApplication,
                     willFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let leftSideDrawerViewController = ExampleLeftSideDrawerViewController()
        let centerViewController = ExampleCenterTableViewController()
        let rightSideDrawerViewController = ExampleRightSideDrawerViewController()

        let navigationController = NavigationController(rootViewController: centerViewController)
        navigationController.restorationIdentifier = RestorationKey.centerNavigation

        let rightSideNavController = NavigationController(rootViewController: rightSideDrawerViewController)
        rightSideNavController.restorationIdentifier = RestorationKey.rightNavigation
        let leftSideNavController = NavigationController(rootViewController: leftSideDrawerViewController)
        leftSideNavController.restorationIdentifier = RestorationKey.leftNavigation

        drawerController = MMDrawerController(center: navigationController,
                                              leftDrawerViewController: leftSideNavController,
                                              rightDrawerViewController: rightSideNavController)
        drawerController.showsShadow = false
        drawerController.restorationIdentifier = RestorationKey.drawer
        drawerController.maximumRightDrawerWidth = Style.maximumRightDrawerWidth
        drawerController.openDrawerGestureModeMask = .all
        drawerController.closeDrawerGestureModeMask = .all

        drawerController.setDrawerVisualStateBlock { drawerController, drawerSide, percentVisible in
            let block = ExampleDrawerVisualStateManager.shared.drawerVisualStateBlock(for: drawerSide)
            block?(drawerController, drawerSide, percentVisible)
        }

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.tintColor = Style.tintColor
        window.rootViewController = drawerController
        self.window = window
        return true
    }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window?.backgroundColor = .white
        window?.makeKeyAndVisible()
        applyScreenshotScenarioIfRequested()
        return true
    }

    func application(_ application: UIApplication, shouldSaveSecureApplicationState coder: NSCoder) -> Bool {
        true
    }

    func application(_ application: UIApplication, shouldRestoreSecureApplicationState coder: NSCoder) -> Bool {
        true
    }

    func application(_ application: UIApplication,
                     viewControllerWithRestorationIdentifierPath identifierComponents: [String],
                     coder: NSCoder) -> UIViewController? {
        guard let drawer = window?.rootViewController as? MMDrawerController else { return nil }
        switch identifierComponents.last {
        case RestorationKey.drawer:
            return drawer
        case RestorationKey.centerNavigation:
            return drawer.centerViewController
        case RestorationKey.rightNavigation:
            return drawer.rightDrawerViewController
        case RestorationKey.leftNavigation:
            return drawer.leftDrawerViewController
        case RestorationKey.leftSideDrawer:
            return Self.topViewController(of: drawer.leftDrawerViewController)
        case RestorationKey.rightSideDrawer:
            return Self.topViewController(of: drawer.rightDrawerViewController)
        default:
            return nil
        }
    }

    private static func topViewController(of viewController: UIViewController?) -> UIViewController? {
        (viewController as? UINavigationController)?.topViewController ?? viewController
    }

    private func applyScreenshotScenarioIfRequested() {
        #if DEBUG
        guard let scenario = ScreenshotScenario.requestedScenario() else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + ScreenshotScenario.applyDelay) { [weak self] in
            guard let drawerController = self?.drawerController else { return }
            ScreenshotScenario.apply(scenario, to: drawerController)
        }
        #endif
    }
}
