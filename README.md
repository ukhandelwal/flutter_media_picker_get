# Flutter Media Picker Getx

Browse local albums, preview photos and videos, and confirm a single item or an ordered selection. The custom Flutter gallery inherits your Material theme and adapts the grid to the available width.

## What changed in 1.1.0

- Switch albums or filter by image and video without losing the order of your selections. Numbered badges show the order returned by Done.
- Tap a thumbnail in the selection strip to revisit its preview. Tap a selected tile again to remove it. Clear selection resets the entire list.
- Each picker has its own state. Pages load 50 items at a time with up to four concurrent grid thumbnail reads. Unavailable previews show a placeholder.
- The picker reloads accessible items after capture. A newly saved photo may be outside the current album, filter or limited selection.

## Installation

Add the following dependency in your `pubspec.yaml` file:

```yaml
dependencies:
  flutter_media_picker_getx: ^1.1.0
```

## Android permissions

Add these entries inside the manifest. Declare `xmlns:tools="http://schemas.android.com/tools"` on the manifest element. Omit unused media types and the camera, write and hardware entries if capture is disabled.

```xml
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
    <uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28" tools:replace="android:maxSdkVersion" />
    <uses-feature android:name="android.hardware.camera" android:required="false" />
    <uses-feature android:name="android.hardware.camera.autofocus" android:required="false" />
```

### Android compile SDK

If `:gallery_saver_plus:checkDebugAarMetadata` reports that the plugin compiles against API 31, see the targeted Gradle configuration in [the example Android build file](example/android/build.gradle). It raises the plugin's compile SDK to the app's compile SDK when needed. Set the app's compile SDK to the API level required by your AndroidX dependencies.

## iOS Permissions

Open `Info.plist` and add the following keys for camera and photo library access:

```xml
<key>NSCameraUsageDescription</key>
<string>We need access to your camera to allow you to capture photos.</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>We need access to your photo library to allow you to select photos and videos.</string>

<key>NSPhotoLibraryAddUsageDescription</key>
<string>We need permission to save photos and videos to your photo library.</string>
```

For CocoaPods builds with camera support, enable `PERMISSION_CAMERA=1` in the existing post-install hook as shown in [the example Podfile](example/ios/Podfile).

## Access and selection

The picker loads all accessible items with full or limited library access. If access is denied, change access in Settings and tap Retry. Camera permission is requested only when you tap the camera icon. Tap the selection icon to enter multi-select mode. The counter and limit both use `mediaCount`. Single selection returns one item. Switching selection modes clears the previous choice. Done calls your callback and leaves navigation to your app.

## Usage

### 1. Import the package
```dart
import 'package:flutter_media_picker_getx/flutter_media_picker_getx.dart';
```

### 2. Launch the MediaPicker
```dart
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MediaPicker(
          title: "Select Media",      // Optional custom title
          columns: 3,                 // Optional fixed grid
          theme: Theme.of(context),   // Optional Material theme
          mediaCount: 10,             // Max items to select
          selection: SelectionEnum.MultiMedia, // Image/Video/Multi
          multiSelection: true,       // Allow multiple
          cameraEnable: true,         // Enable camera capture
          onPressedConfirm: myCallback,
        ),
      ),
    );
  },
  child: Text("Open Picker"),
);
```

### 3. Handle the Callback
```dart
Future<void> myCallback({required dynamic value}) async {
  if (value is List<MediaItem>) {
    for (var media in value) {
      final file = await media.assetEntity.file;
      print("Selected file (${media.type}): ${file?.path}");
    }
  } else if (value is MediaItem) {
    final file = await value.assetEntity.file;
    print("Selected file (${value.type}): ${file?.path}");
  }
}
```

## Parameters

| Parameter | Type | Description |
| :--- | :--- | :--- |
| `columns` | `int?` | Optional positive column count. Defaults to an adaptive grid. |
| `theme` | `ThemeData?` | Overrides the inherited theme for the picker and camera. |
| `title` | `String?` | Optional custom title for the AppBar. |
| `mediaCount` | `int` | Maximum number of items allowed for selection (Default: 10). |
| `selection` | `SelectionEnum` | Filter media type: `Images`, `Videos`, or `MultiMedia`. |
| `multiSelection` | `bool` | Enables multi-select mode (Default: false). |
| `cameraEnable` | `bool` | Shows camera icon to capture new media (Default: false). |
| `onPressedConfirm` | `Function` | Callback returning the selected `MediaItem` or `List<MediaItem>`. |

## Example Project

Check the `example` folder for a complete implementation demonstrating single and multi-select flows.
