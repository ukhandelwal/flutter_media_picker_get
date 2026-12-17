## 1.1.1

* Replace the separate callback snippets with a complete Flutter widget that closes the picker and handles single and multiple selections.
* Clarify Android and iOS setup, parameter defaults, preview controls and how to handle unavailable files.
* No changes to the public API or runtime behavior.

## 1.1.0

* Keep selection actions usable with large text and separate thumbnail preview and removal taps.
* Support newer camera, permission_handler and sensors_plus versions while retaining the previous dependency ranges.
* Browse albums with an adaptive themed grid, configurable `columns` and `theme`, labeled controls and image or video previews.
* Preserve ordered selections across pages, filters and albums with numbered badges and a selection strip.
* Isolate picker state, deduplicate pages and bound concurrent grid thumbnail reads.
* Request library access for the active filter and show limited or denied access.
* Ask for camera permission on tap and handle missing cameras and interrupted initialization.
* Enforce `mediaCount` in multi-select mode, including after filter changes.
* Show placeholders for unavailable thumbnails, retry failed loads and ignore stale pages.

## 1.0.0

* **New Features**:
    * Added `title` parameter to `MediaPicker` for custom AppBar titles.
    * Added "All" option to media type selection (Images + Videos).
    * Integrated automatic sorting by creation date (newest first).
* **Bug Fixes**:
    * Fixed video tab display issue where videos were not showing correctly.
    * Fixed instant gallery refresh after capturing photos from the internal camera.
    * Fixed video preview playback and initialization logic.
    * Fixed crash in thumbnail generation for non-standard assets.
* **Improvements**:
    * Renamed project files to follow Dart naming conventions (`snake_case`).
    * Added comprehensive DartDoc comments for public API elements.
    * Updated dependencies and optimized media fetching performance.
    * Cleaned up redundant boilerplate and demo files.

## 0.0.6

*  Update file get code

## 0.0.1

*  Multi-media selection (Images and Videos)
*  Single or multiple selection support
*  Camera integration
*  Customizable media count limit
