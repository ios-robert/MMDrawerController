# MMDrawerController
`MMDrawerController` is a side drawer navigation container view controller designed to support the growing number of applications that leverage the side drawer paradigm. This library is designed to exclusively support side drawer navigation in a light-weight, focused approach while exposing the ability to provide custom animations for presenting and dismissing the drawer.

The library is written in Swift and is distributed with Swift Package Manager. See [CHANGELOG.md](CHANGELOG.md) for the release notes.

---
## Requirements
* iOS 15.0 or later
* Swift 5.9 or later (Xcode 15 or later)

---
## Installing MMDrawerController
Add the package with Swift Package Manager. In Xcode, choose **File > Add Package Dependencies…** and enter the repository URL, or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/ios-robert/MMDrawerController.git", from: "1.0.0")
],
targets: [
    .target(name: "MyApp", dependencies: ["MMDrawerController"])
]
```

Then import the module:

```swift
import MMDrawerController
```

The classes `MMDrawerController`, `MMDrawerVisualState` and `MMDrawerBarButtonItem` have fixed Objective-C runtime names, so storyboards and archives can refer to them. In Interface Builder, set the module of the custom class to `MMDrawerController`, or to your own module for a subclass.

---
## Creating a Drawer Controller
Creating a `MMDrawerController` is as easy as creating a center view controller and the drawer view controllers, and init'ing the drawer.

```swift
let leftDrawer = UIViewController()
let center = UIViewController()
let rightDrawer = UIViewController()

let drawerController = MMDrawerController(center: center,
                                          leftDrawerViewController: leftDrawer,
                                          rightDrawerViewController: rightDrawer)
```

Open, close and toggle a drawer with a completion block or with `async`/`await`:

```swift
drawerController.open(.left, animated: true, completion: nil)

let finished = await drawerController.closeDrawer(animated: true)
```

---
## Features

### UINavigationController Support
`MMDrawerController` seamlessly accepts a `UINavigationController` as the `centerViewController`, and will update all of the gesture support automatically. In addition, any child view controller contained within the `UINavigationController` will have access to the parent drawer controller using the extension explained [below](#accessing-the-drawer-controller-from-a-child-view-controller).

### UIGestureRecognizer Support
`MMDrawerController` exposes gesture support for opening and closing the drawer through two masks, one for opening and one for closing. The options are as follows:

* **MMOpenDrawerGestureMode**
  * **.panningNavigationBar**: The user can open the drawer by panning anywhere on the navigation bar.
  * **.panningCenterView**: The user can open the drawer by panning anywhere on the center view.
  * **.bezelPanningCenterView**: The user can open the drawer by starting a pan anywhere within 20 points of the bezel.
  * **.custom**: The developer can provide a callback block to determine if the gesture should be recognized. More information below.

* **MMCloseDrawerGestureMode**
  * **.panningNavigationBar**: The user can close the drawer by panning anywhere on the navigation bar.
  * **.panningCenterView**: The user can close the drawer by panning anywhere on the center view.
  * **.bezelPanningCenterView**: The user can close the drawer by starting a pan anywhere within the bezel of the center view.
  * **.tapNavigationBar**: The user can close the drawer by tapping the navigation bar.
  * **.tapCenterView**: The user can close the drawer by tapping the center view.
  * **.panningDrawerView**: The user can close the drawer by panning anywhere on the drawer view.
  * **.custom**: The developer can provide a callback block to determine if the gesture should be recognized. More information below.

You are free to set whatever combination you want for opening and closing. Note that these gestures may impact touches sent to the child view controllers, so be sure to use these appropriately for your application. For example, you wouldn't want `.panningCenterView` set if a `MKMapView` is your center view controller, since it would intercept the pan meant for moving around the map.

#### Custom Gesture Recognizer Support
You can provide a callback block to determine if a gesture should be recognized using the `setGestureShouldRecognizeTouch(_:)` method. This method provides three parameters - the drawer controller, the gesture, and the touch. As a developer, you are responsible for inspecting those elements and determining if the gesture should be recognized or not. Note the block is only consulted if you have set `.custom` on the appropriate mask.

For example, lets say you have a center view controller that contains a few elements, and you only want the pan gesture to be recognized to open the drawer when the touch begins within a certain subview. You would make sure that the `openDrawerGestureModeMask` contains `.custom`, and you could set a block below as so:

```swift
drawerController.setGestureShouldRecognizeTouch { drawerController, gesture, touch in
    guard let drawerController, drawerController.openSide == .none,
          gesture is UIPanGestureRecognizer, let touch else { return false }
    let customView = myCustomSubview
    return customView.bounds.contains(touch.location(in: customView))
}
```
Note that you would not want the `openDrawerGestureModeMask` to contain `.panningCenterView`, since that would take over and be applied automatically regardless of where the touch begins within the center view.

### Custom Drawer Open/Close Animations
`MMDrawerController` provides a callback block that allows you to implement your own custom state for the drawer controller when an open/close or pan gesture event happens. Within the block, you are responsible for updating the visual state of the drawer controller, and the drawer controller will handle animating to that state.

For example, to set the alpha of the side drawer controller from 0 to 1 during an animation, you would do the following:

```swift
drawerController.setDrawerVisualStateBlock { drawerController, drawerSide, percentVisible in
    let sideDrawerViewController: UIViewController?
    switch drawerSide {
    case .left: sideDrawerViewController = drawerController?.leftDrawerViewController
    case .right: sideDrawerViewController = drawerController?.rightDrawerViewController
    default: sideDrawerViewController = nil
    }
    sideDrawerViewController?.view.alpha = percentVisible
}
```

In addition, `MMDrawerController` ships with several prebuilt animations to let you go crazy right out of the box. More information can be found [below](#prebuilt-example-animations).

### Center View Controller Interaction Mode
When a drawer is open, you can control how a user can interact with the center view controller.

* **.none**: The user can not interact with any content in the center view.
* **.full**: The user can interact with all content in the center view.
* **.navigationBarOnly**: The user can interact with only content on the navigation bar. The setting allows the menu button to still respond, allowing you to toggle the drawer closed when it is open. This is the default setting.

### Accessing the Drawer Controller from a Child View Controller
Every `UIViewController` has the `mm_drawerController` property, which returns the nearest drawer controller in its parent chain, and `mm_visibleDrawerFrame`.

```swift
mm_drawerController?.toggle(.left, animated: true, completion: nil)
```

### State Restoration
`MMDrawerController` supports iOS state restoration. In order to opt in to state restoration for `MMDrawerController`, you must set the `restorationIdentifier` of your drawer controller. Instances of your `centerViewController`, `leftDrawerViewController` and `rightDrawerViewController` must also be configured with their own `restorationIdentifier` (and optionally a restorationClass) if you intend for those to be restored as well. If your MMDrawerController had an open drawer when your app was sent to the background, that state will also be restored. Secure state restoration (`application(_:shouldSaveSecureApplicationState:)` and `application(_:shouldRestoreSecureApplicationState:)`) is supported.

## Status Bar Support
### Child View Controller Support
The child view controllers determine the state of the status bar, including its style and whether or not it is hidden. This value will also be updated anytime the open side changes state, meaning that a side drawer can provide a different value than the center view controller.

If you do not want the drawer controller to consult the child view controllers for this state, you should subclass `MMDrawerController`, override `childForStatusBarStyle` and `childForStatusBarHidden`, and return `nil` for both.

### Custom Status Bar Background View
If you have a contrasting colors between your center view controller and your drawer controllers, the status bar handling could cause your application to look less than ideal. `MMDrawerController` supports drawing a custom status bar area at the top of the screen, to give you an area to display the status bar with a constant color, while allowing you to draw custom content below the status bar without worrying about the color of your navigation bars or the top of your content running up underneath the status bar.

To enable a custom status bar, simple set `showsStatusBarBackgroundView` to `true`. By default, this will draw a black a view underneath the status bar, and adjust your to content to be laid out lower than the status bar. If you would like a custom status background color, you can set `statusBarViewBackgroundColor` to whatever color you desire.

---
## Subclassing
`MMDrawerController` is an `open` class. These members are meant for subclasses:

* `tapGestureCallback(_:)` and `panGestureCallback(_:)`
* `gestureRecognizer(_:shouldReceive:)`
* `prepare(toPresentDrawer:animated:)`
* `closeDrawer(animated:velocity:animationOptions:completion:)` and `open(_:animated:velocity:animationOptions:completion:)`
* `prepareDrawerForSizeTransition(to:)` and `animateDrawerAlongsideSizeTransition(to:)`, which are called from `viewWillTransition(to:with:)`
* `maximumDrawerWidth(for:containerSize:)`, which sets the drawer widths for a new size (see [Size Changes](#size-changes))

Note that several methods assume and require you to call super, so be sure to follow that convention.

---
## Size Changes
`maximumLeftDrawerWidth` and `maximumRightDrawerWidth` are fixed values. When the size of the drawer controller view changes (rotation, a foldable phone that folds or unfolds, iPad multitasking), the drawer widths stay the same. The center view and the drawers keep their place for the open side.

If a drawer width depends on the container size, override `maximumDrawerWidth(for:containerSize:)`. The drawer controller calls it during every size transition, inside the transition animation, and applies a value greater than 0. Return `nil` to keep the current width. The default implementation returns `nil`.

```swift
final class FullWidthDrawerController: MMDrawerController {
    override func maximumDrawerWidth(for drawerSide: MMDrawerSide, containerSize: CGSize) -> CGFloat? {
        drawerSide == .left ? containerSize.width : nil
    }
}
```

You can also override `viewWillTransition(to:with:)`. Call super first, then set the width inside the alongside animation:

```swift
override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
    super.viewWillTransition(to: size, with: coordinator)
    coordinator.animate(alongsideTransition: { _ in
        self.maximumLeftDrawerWidth = size.width
    }, completion: nil)
}
```

`animationVelocity` is in points per second. When the drawer width changes, the open and close animations take a different time. To keep the same duration, set `animationVelocity` again from the new width, for example `animationVelocity = width / duration`.

The status bar background view (`showsStatusBarBackgroundView`) uses the height of the status bar of the window scene, else the top safe area inset, else 20 points when the view is not in a window. The height is updated when the safe area changes.

---
## Bells and Whistles
A few extras to make your life easier...

### MMDrawerBarButtonItem
A standard menu button that you can use in any `UINavigationBar`. The color is determined by the `tintColor`.

```swift
navigationItem.leftBarButtonItem = MMDrawerBarButtonItem(target: self, action: #selector(leftDrawerButtonPress(_:)))
```

The color and shadow methods are deprecated and have no effect.

### Prebuilt Example Animations
In order to make it as easy as possible for you to use this library, we built some of the common animations we see out there today. Use any of the prebuilt visual states of `MMDrawerVisualState`.

For example, if you wanted to use a slide and scale animation, you would do the following:

```swift
drawerController.setDrawerVisualStateBlock(MMDrawerVisualState.slideAndScaleBlock())
```

And that's it...

Here's a quick list of the built in animations:

* **Slide** (`slideVisualStateBlock()`): The drawer slides at the same rate as the center view controller.
* **Slide and Scale** (`slideAndScaleBlock()`): The drawer slides and scales up at the same time, while also alpha'ing from 0.0 to 1.0.
* **Swinging Door** (`swingingDoorVisualStateBlock()`): The drawer swings in along a hinge on the center view controller.
* **Parallax** (`parallaxVisualStateBlock(withParallaxFactor:)`): The drawer slides in at a slower rate than the center view controller, giving a parallax effect.

### Stretchy Drawer
By default, the side drawer will stretch if the user pans past the maximum drawer width. This gives a playful stretch effect. You can disable this by setting `shouldStretchDrawer` to `false`, or you can make your own overshoot animation by creating a custom visual state block and setting up custom transforms for when percentVisible is greater than 1.0

### Bounce Preview
To make your side drawer more discoverable, it may be helpful to bounce the drawer the first time your user launches the app. You can use the `bouncePreview(for:completion:)` method to easily do this.

If you would like to bounce a custom distance, you can use `bouncePreview(for:distance:completion:)`.

### Nifty Example
The KitchenSink example app (`KitchenSink/MMDrawerControllerKitchenSink.xcodeproj`, also in `MMDrawerController.xcworkspace`) shows off all the features of the library. It is written in Swift and uses the package from the local folder. Give it a whirl.

---
## Running the Tests
Open `MMDrawerController.xcworkspace`, select the `MMDrawerController` scheme and an iOS simulator, and run **Product > Test**, or:

```sh
xcodebuild test -workspace MMDrawerController.xcworkspace -scheme MMDrawerController \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro Max'
```

`Tools/compare_api_contract.py` compares the public API with the 1.0.0 contract in `Tests/APIReference/`.

---
## What this Library Doesn't Do
In order to keep this library light-weight, we had to make some design trade off decisions. Specifically, we decided this library would NOT DO the following:

* Top or bottom drawer views
* Displaying both drawers at one time
* Displaying a minimum drawer width
* Support container view controllers other than `UINavigationController` (such as `UITabBarController` or `UISplitViewController`) as the center view controller.
* Support presenting the drawer above the center view controller (like the Google+ app).

We're sure this list will grow over time. But that's the cost of keeping something maintainable :)

---
## Workarounds/FAQs
#### How do I support editing/dragging cells in a tableview in the center view controller?
The best way to support this is to set the open/close mask to `[]` while editing is enabled, and restore the mask when editing is finished. This will allow the proper gestures/touches to be passed all the way to the table view.

---
## Author
Robert Hoang

---
## Feedback
We'd love to hear feedback on the library. Create Github issues.

---
## License
`MMDrawerController` is available under the MIT license. See the LICENSE file for more info.
