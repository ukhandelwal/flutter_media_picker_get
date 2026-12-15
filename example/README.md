# Media picker example

Run `flutter pub get` and `flutter run` here on an Android or iOS test device. Open **Picker** to browse images and videos. The example follows system brightness and uses three columns on phones and five on wider screens.

Tap a tile to preview it, or tap **Select multiple** and choose up to ten items. Switch albums and filters, then check the numbered badges and preview strip. **Done** reports the selected counts. **Clear selection** resets the list. The camera button requests access on first use.

On Android, this example uses the app ID `com.ukhandelwal.flutter_media_picker_getx.example`. It installs separately from apps using the default Flutter example ID.

## Checks

Run `flutter analyze` and `flutter test` in this directory. For the integration test, seed the test library with an image and set the example's Photos permission to match the chosen case. Respond to system prompts if shown.

```sh
flutter test integration_test/picker_test.dart --dart-define=ACCESS=full
flutter test integration_test/picker_test.dart --dart-define=ACCESS=limited
flutter test integration_test/picker_test.dart --dart-define=ACCESS=denied
```

Use limited access on iOS or Android 14 and newer. Include at least one photo in the allowed set. On a camera-equipped device, also check denial, capture, switching lenses, backgrounding and closing the camera while it starts. Test video playback with a local video and confirm scrolling through a large library loads subsequent pages.
