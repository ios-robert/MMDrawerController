# MMDrawerController Changelog

## 1.0.0 (Wednesday, December 2, 2026)

### New
* Side drawer container view controller written in Swift, with left and right drawers, gesture masks for opening and closing, center interaction modes, a status bar background view, stretchy drawers and bounce preview.
* Distributed with Swift Package Manager. The package `MMDrawerController` has one library product with the same name.
* Minimum deployment target is iOS 15.0.
* `async` variants of every method that takes a completion block, for example `let finished = await drawerController.closeDrawer(animated: true)`.
* Size transition hooks for subclasses: `prepareDrawerForSizeTransition(to:)` and `animateDrawerAlongsideSizeTransition(to:)`. They are called from `viewWillTransition(to:with:)`. Overrides must call super.
* Prebuilt visual states in `MMDrawerVisualState`: slide, slide and scale, swinging door and parallax.
* `MMDrawerBarButtonItem`: a hamburger menu button that uses the tint color.
* State restoration, including secure state restoration.
* Key-value observing of the `@objc` properties. Key-value coding and Interface Builder runtime attributes can set `openDrawerGestureModeMask` and `closeDrawerGestureModeMask` as integers.
* The classes `MMDrawerController`, `MMDrawerVisualState` and `MMDrawerBarButtonItem` have fixed Objective-C runtime names for storyboards and archives.
* The KitchenSink example app shows all features and uses the package from the local folder.
* Unit tests (XCTest) cover the drawer behavior, the view controller lifecycle, the visual states, the bar button item and the public API. `Tools/compare_api_contract.py` checks the public API against the 1.0.0 contract.
