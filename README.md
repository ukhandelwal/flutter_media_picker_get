# Flutter Media Picker GetX

**1.1.1 · Android and iOS** — Choose photos and videos from local albums in a Flutter gallery that follows your Material theme. Preview a photo, play a video or take a new photo without leaving the picker.

| What you need | How it works |
| --- | --- |
| One photo | Open `MediaPicker` with `onPressedConfirm`. Tap a photo and then **Done** to receive a `MediaItem`. |
| Photos and videos | Set `selection: SelectionEnum.MultiMedia` to show **All**, **Images** and **Videos**. |
| Ordered selection | Set `multiSelection: true`, then tap the selection icon. **Done** passes a `List<MediaItem>` to your callback in tap order, up to `mediaCount` (default 10). |
| Photo capture | Set `cameraEnable: true`. Camera access is requested when the user taps the camera. |
| Custom layout | Set `columns` for a fixed grid or omit it for adaptive sizing. Pass `theme` to override the app theme. |

**Before opening the picker**, add the dependency and configure [Android permissions](#android-permissions) or [iOS permissions](#ios-permissions). See the [usage example](#usage) for navigation and file access. Your callback controls when the picker closes. Handle a null file or a failed read if access changes.

## Installation

Add the package under `dependencies` in your app’s `pubspec.yaml`.

```yaml
dependencies:
  flutter_media_picker_getx: ^1.1.1
```

Run the following command from your app directory.

```sh
flutter pub get
```

## Usage

### Open the picker and handle Done

After configuring permissions, save this widget as `lib/pick_media_button.dart`.
Import it in your screen and place `const PickMediaButton()` inside a
`Scaffold` under `MaterialApp`. Tap a tile for a single item
or tap the selection icon first to choose up to 10 items.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_media_picker_getx/flutter_media_picker_getx.dart';

class PickMediaButton extends StatelessWidget {
  const PickMediaButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () => openPicker(context),
      child: const Text('Pick media'),
    );
  }

  Future<void> openPicker(BuildContext context) async {
    final items = await Navigator.push<List<MediaItem>>(
      context,
      MaterialPageRoute<List<MediaItem>>(
        builder: (pickerContext) => MediaPicker(
          title: 'Media Picker',
          columns: MediaQuery.sizeOf(pickerContext).width > 600 ? 5 : 3,
          selection: SelectionEnum.MultiMedia,
          multiSelection: true,
          mediaCount: 10,
          cameraEnable: true,
          onPressedConfirm: ({required dynamic value}) {
            final selected = value is List<MediaItem>
                ? value
                : [value as MediaItem];
            Navigator.pop<List<MediaItem>>(pickerContext, selected);
          },
        ),
      ),
    );

    // Back closes the picker without a selection.
    if (!context.mounted || items == null) return;

    final photos = items.where((m) => m.type == MediaType.image).length;
    final videos = items.length - photos;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Photos $photos · Videos $videos')),
    );
  }
}
```

**Done** calls `onPressedConfirm` with one `MediaItem` in single mode or
a `List<MediaItem>` in tap order in multi-select mode. The example wraps a
single item in a list so the calling screen can handle both modes together.

### Read the selected files

To process files, add this loop at the end of `openPicker`, after the
`showSnackBar` call. This keeps all uses of `context` before the file reads.
Each read can fail independently if the asset is deleted or access changes.

```dart
for (final item in items) {
  try {
    final file = await item.assetEntity.file;
    if (file == null) continue;
    debugPrint('Selected ${item.type} · ${await file.length()} bytes');
  } catch (error) {
    debugPrint('Could not read ${item.type}: $error');
  }
}
```

## Android permissions

Edit `android/app/src/main/AndroidManifest.xml`. Add the following entries
inside the existing `<manifest>` element, before `<application>`. The example
supports both photos and videos. For an image-only picker, omit
`READ_MEDIA_VIDEO`. For a video-only picker, omit `READ_MEDIA_IMAGES`.

```xml
<uses-permission
    android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
<uses-permission
    android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />
```

For photo capture, add `xmlns:tools="http://schemas.android.com/tools"`
to the existing opening `<manifest>` tag if missing. Add these entries
alongside the library permissions.

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission
    android:name="android.permission.WRITE_EXTERNAL_STORAGE"
    android:maxSdkVersion="28"
    tools:replace="android:maxSdkVersion" />
<uses-feature
    android:name="android.hardware.camera"
    android:required="false" />
<uses-feature
    android:name="android.hardware.camera.autofocus"
    android:required="false" />
```

See the [example manifest](example/android/app/src/main/AndroidManifest.xml)
for the complete layout.

### Android compile SDK

The [example app](example/android/app/build.gradle) uses compile SDK 37 or later for its Android permission plugin. Install Android SDK Platform 37 if needed. This setting is separate from the minimum device API level.

If `:gallery_saver_plus:checkDebugAarMetadata` reports that the plugin compiles against API 31, see the targeted Gradle configuration in [the example Android build file](example/android/build.gradle). It raises the plugin's compile SDK to the app's compile SDK when needed. Set the app's compile SDK to the API level required by your AndroidX dependencies.

## iOS permissions

Add the library usage description inside the top-level `<dict>` in
`ios/Runner/Info.plist`. Adapt the wording to your app.

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Choose photos and videos to preview and share in the app.</string>
```

If you enable photo capture, also describe camera access and saving photos.

```xml
<key>NSCameraUsageDescription</key>
<string>Take a photo from the picker.</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>Save captured photos to your library.</string>
```

For CocoaPods builds with camera support, enable `PERMISSION_CAMERA=1` in the existing post-install hook as shown in [the example Podfile](example/ios/Podfile).

## Access and selection

- **Limited access** shows only the items shared with the app. After changing the selection in system settings, tap the refresh icon beside **Limited library access**.
- **Denied access** blocks gallery browsing. Grant access in system settings, return to the picker and tap **Retry**.
- **Empty gallery** shows **Refresh**. If loading fails, **Retry** requests the failed page again.
- **Multi-select** starts when you tap the selection icon. Tap a selected tile again to remove it. Switching between single and multi-select clears the current choice.
- **Preview** opens when you tap a tile in single mode or a selected thumbnail in multi-select mode. Closing the preview keeps the choice. Use the thumbnail’s **×** to remove it.
- **Camera** requests permission on tap and captures still photos. A saved photo is not automatically selected. Choose an album containing the photo. In mixed mode, use **Images** or **All**. A video-only picker cannot display captured photos.

## Parameters

| Parameter | Type | Default and behavior |
| --- | --- | --- |
| `onPressedConfirm` | `void Function({required dynamic value})` | Required. Receives a single `MediaItem` or an ordered `List<MediaItem>` through the named argument `value`. |
| `selection` | `SelectionEnum` | Defaults to `SelectionEnum.Images`. Use `SelectionEnum.Videos` for videos only or `SelectionEnum.MultiMedia` for both. |
| `multiSelection` | `bool` | Defaults to `false`. Set to `true` to show the selection mode toggle. |
| `mediaCount` | `int` | Defaults to `10`. Limits the number of items in multi-select mode. Use a positive number. |
| `cameraEnable` | `bool` | Defaults to `false`. Shows the photo capture button when enabled. |
| `columns` | `int?` | Defaults to `null` for an adaptive grid of 2 to 8 columns. Supply a positive integer to fix the count. |
| `theme` | `ThemeData?` | Defaults to the inherited theme. Applies to the picker and camera. |
| `title` | `String?` | Defaults to **Choose photos**, **Choose videos** or **Choose media**, depending on `selection`. |

## What changed in 1.1.1

This documentation update adds a complete [picker example](#usage) and clarifies permissions, selection modes and file access. The public API and runtime behavior are unchanged from 1.1.0.

## What changed in 1.1.0

- Switching albums or using the built-in filters preserves selection order. Changing the widget’s `selection` property resets the selection. Numbered badges show the order returned by Done.
- Tap a thumbnail in the selection strip to revisit its preview. Tap **×** on a selected thumbnail to remove just that item. **Clear all** resets the list.
- Each picker has its own state. The picker requests up to 50 items per page with up to four concurrent grid thumbnail reads. Unavailable previews show a placeholder.
- The picker reloads accessible items after capture. A newly saved photo may be outside the current album, filter or limited selection.

## Example Project

See [example/lib/main.dart](example/lib/main.dart) for a complete implementation demonstrating single and multi-select flows.
