import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_media_picker_getx/flutter_media_picker_getx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';

void main() {
  const channel = MethodChannel('com.fluttercandies/photo_manager');
  for (final size in [const Size(320, 640), const Size(720, 360)]) {
    testWidgets('limited gallery, preview, order and clear at $size',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final permissions = <int>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        switch (call.method) {
          case 'requestPermissionExtend':
            permissions.add(call.arguments['androidPermission']['type'] as int);
            return PermissionState.limited.index;
          case 'getAssetPathList':
            return {
              'data': [
                {'id': 'a', 'name': 'Recents', 'isAll': true},
                {'id': 'b', 'name': 'Trips', 'isAll': false}
              ]
            };
          case 'getAssetListPaged':
            return {
              'data': [
                for (final id in ['1', '2', '3'])
                  {'id': id, 'type': 1, 'width': 100, 'height': 100}
              ]
            };
          default:
            return null;
        }
      });
      dynamic result;
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: const TextScaler.linear(1.4)),
              child: MediaPicker(
                  selection: SelectionEnum.MultiMedia,
                  cameraEnable: true,
                  theme: size.width < 400 ? ThemeData.dark() : null,
                  columns: 3,
                  multiSelection: true,
                  mediaCount: 2,
                  onPressedConfirm: ({required value}) => result = value))));
      await tester.pumpAndSettle();
      expect(permissions, [RequestType.common.value]);
      expect(find.text('Limited library access'), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Finder tile(int i) => find.byKey(ValueKey('tile-$i'));
      await tap(tile(1));
      await tap(find.byTooltip('Close preview'));
      expect(find.byTooltip('Close preview'), findsNothing);
      await tap(find.text('Done'));
      expect((result as MediaItem).id, '2');
      await tap(find.byTooltip('Select multiple'));
      await tap(tile(2));
      await tap(find.byTooltip('Preview selection 1'));
      expect(find.text('1/2'), findsOneWidget);
      await tap(find.byTooltip('Close preview'));
      await tap(find.text('Recents'));
      await tap(find.widgetWithText(PopupMenuItem<AssetPathEntity>, 'Trips'));
      if (tile(0).evaluate().isEmpty) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -140));
        await tester.pumpAndSettle();
      }
      await tap(tile(0));
      expect(find.text('2/2'), findsOneWidget);
      await tap(find.text('Done'));
      expect((result as List<MediaItem>).map((e) => e.id), ['3', '1']);
      await tap(find.byTooltip('Remove selected item 1'));
      expect(find.text('1/2'), findsOneWidget);
      await tap(find.text('Done'));
      expect((result as List<MediaItem>).map((e) => e.id), ['1']);
      await tap(find.byTooltip('Clear selection'));
      expect(find.text('0/2'), findsOneWidget);
      await tap(find.text('Videos'));
      expect(permissions.last, RequestType.video.value);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('failed album load can retry into an empty gallery',
      (tester) async {
    bool fail = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      if (call.method == 'requestPermissionExtend') {
        return PermissionState.authorized.index;
      }
      if (fail) throw PlatformException(code: 'offline');
      return {'data': []};
    });
    await tester.pumpWidget(MaterialApp(
        home: MediaPicker(onPressedConfirm: ({required value}) {})));
    await tester.pumpAndSettle();
    expect(find.text('Could not load media.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No media available'), findsOneWidget);
  });
}
