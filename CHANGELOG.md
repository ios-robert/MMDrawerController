# MMDrawerController Changelog

## 1.1.0 (Friday, December 4, 2026)

### New
* `maximumDrawerWidth(for:containerSize:)`: an `open` method that lets a subclass set the drawer widths for a new container size. The drawer controller calls it during every size transition and applies a value greater than 0. The default implementation returns `nil`, so the drawer widths do not change.
* After a size transition, the center view and the drawers are laid out for the open side and the new size. Without a width change, the frames are the same as in 1.0.0. A drawer that is opening or closing with an animation is not interrupted.
* README: new section "Size Changes".

### Fixed
* The status bar background view (`showsStatusBarBackgroundView`) uses the real status bar height (window scene status bar, else the top safe area inset) instead of a fixed 20 points, and follows safe area changes. 20 points stays as the fallback when the view is not in a window. Apps that enable this view on devices with a notch or Dynamic Island get a taller background view.
* The swinging door visual state rasterizes the drawer at the display scale of the drawer controller instead of `UIScreen.main.scale`.
* `prepareDrawerForSizeTransition(to:)` resets the visual state once when a pan is cancelled, not once per gesture recognizer.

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
