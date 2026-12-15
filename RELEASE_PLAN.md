# flutter_media_picker_getx 1.1.0

The minor release includes all fixes originally planned for 1.0.1. Keep the custom picker, existing constructor calls, MediaItem, enum names and named callback. Defer a system picker and typed result API.

## Acceptance criteria

- Open two independent pickers. No album, selection, preview or permission result crosses routes. Existing callers receive one MediaItem or a list in tap order.
- Test limits of 2 and 12, removal and replacement, and single selection. Verify badges, count, clear, preview and confirmation across albums, filters and pages.
- Exercise a gallery of at least 1,000 assets. Return overlapping pages, delayed filters and failed loads. Expect unique IDs, no stale updates, retry of the same page and at most four concurrent grid thumbnail reads per picker. Missing or corrupt thumbnails show placeholders.
- Verify light and dark themes, narrow and landscape layouts, enlarged text, labeled actions, empty and loading states, retry and limited-access messaging.
- Run format, package and example analysis and tests, and the example integration flow through main and Picker.
- On Android 13, Android 14+ and iOS, test full and denied library access plus limited access where supported. Use a large library, rapidly change filters, preview an image and play a video. Select across albums, confirm order, reopen and verify no retained selection.
- On devices, verify camera permission only after tap, denial and return to gallery, capture and refresh, switching lenses, background/resume and closing during initialization. Test missing hardware too.

## Publication

Inspect the candidate diff and archive, check Git tags and pub.dev for version availability, and require a successful dart pub publish --dry-run. Record results and remaining checks before publication. Only publish the verified commit with authorized uploader access and required approvals. Verify 1.1.0 on pub.dev before tagging the release.

## Verification record

- Pub.dev returned 1.0.0 as the current version and no 1.1.0. No matching remote tag was found.
- Formatting passed for the Dart files changed in this release. Package and example analysis passed. The package passed 19 tests, and the example passed its widget test through the Picker button.
- The iOS 26.5 simulator passed the native denied-access integration flow, including retry and back navigation. The build used a temporary Xcode override for deployment target 15 and the active architecture. The full-access run reached the system Photos prompt and timed out. Limited access and real camera hardware still need verification.
- The clean local candidate passed the pub dry run with zero warnings and a 285 KB compressed archive. Review the candidate diff and repeat the dry run after any package changes.
- The Android arm64 debug example APK assembled successfully using checksum-verified Flutter engine artifacts and locally cached AndroidX dependencies. Its merged manifest includes the camera and Android 14 selected-media permissions.
- The APK installed on the Android 14 emulator and an image was added to its library. Automated native Android execution was stopped before a result at Udit’s request. Android 13 and Android 14+ runtime validation are assigned to the manual pass.
- Publication is pending the remaining device checks and an authenticated, authorized pub.dev uploader. No release tag was created.
