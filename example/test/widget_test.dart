import 'package:example/main.dart' as example;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Picker survives library and camera denial', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final messenger = tester.binding.defaultBinaryMessenger;
    var cameraRequests = 0;
    var libraryRequests = 0;
    messenger.setMockMethodCallHandler(
        const MethodChannel('com.fluttercandies/photo_manager'), (call) async {
      if (call.method == 'requestPermissionExtend') libraryRequests++;
      return 2; // PermissionState.denied
    });
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (call) async {
      if (call.method == 'requestPermissions') {
        cameraRequests++;
        return {1: 0}; // Camera denied
      }
      return 0;
    });
    example.main();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Picker'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Allow library'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(libraryRequests, 2);
    expect(cameraRequests, 0);
    await tester.tap(find.byIcon(Icons.camera_alt));
    await tester.pumpAndSettle();
    expect(cameraRequests, 1);
    expect(find.textContaining('Camera access denied'), findsOneWidget);
    await tester.tap(find.text('Back to gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.select_all));
    await tester.pumpAndSettle();
    expect(find.text('0/10'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ElevatedButton, 'Picker'), findsOneWidget);
  });
}
