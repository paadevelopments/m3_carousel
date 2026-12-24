## 1.0.0

* Initial release.

## 1.0.1

* Updated `README.md`.

## 1.0.2

* Updated `README.md`.

## 2.0.0

* Added support for hero, contained and uncontained carousels.
* Optimized carousel animations.

## 2.0.1

* Updated listing constraints

## 2.0.2

* Added `singleSwipeGestureSensitivityRange`.
* Fixed unequal outer padding for `uncontained` carousels.
* Added the appropriate splash effect to carousel items.

## 2.1.0

* Updated to use enums
* Resolved some lint issues

## 2.1.1
* Updated Flutter version to 3.44.0 and migrated Viewport cache extent.

## 2.1.2

* Refactored the package into a modular `lib/src/` layout (carousel view, controller, theme, scroll physics, and weighted/fixed-extent slivers).
* Added `axis` support for horizontal and vertical scrolling.
* Added `fixedPulseDelta` and centralized defaults via `CarouselTheme`.
* Raised environment constraints to Dart `^3.12.0` and Flutter `>=3.38.0`.
* Updated the example Android Gradle / AGP setup for AGP 9 compatibility.

## 2.1.3
* Refactored pulse animation to use a stable content layout and animated clipping window to prevent layout shifts.

## 2.1.4
* Added package topics and updated documentation assets.

## 2.1.5
* Updated Flutter version to 3.47.0 and raised environment constraints to Dart `^3.13.0` and Flutter `>=3.47.0`.
* Added `material_ui` 1.7.0 dependency.

## 2.1.6
* Updated `material_ui` to 1.14.0, `motor` to 2.0.0 and `flutter_lints` to 6.0.0.
* Item and "Show all" container transforms now cross-fade the origin content, and hide the origin while open.
* Items with a `transform` now open immediately on tap instead of after the tap pulse.
* Added an optional `originBoundary` to `M3CarouselContainerTransform.show`.
