import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter_media_picker_getx/src/controller/camera_controller_x.dart';
import 'package:flutter_media_picker_getx/src/controller/media_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';

class Asset extends Fake implements AssetEntity {
  Asset(this.id, {this.type = AssetType.image});
  @override
  final String id;
  @override
  final AssetType type;
  static int active = 0;
  static int peak = 0;

  @override
  Future<Uint8List?> thumbnailDataWithSize(
    ThumbnailSize size, {
    ThumbnailFormat format = ThumbnailFormat.jpeg,
    int quality = 100,
    dynamic progressHandler,
    dynamic cancelToken,
    int frame = 0,
  }) async {
    active++;
    if (active > peak) peak = active;
    await Future<void>.delayed(Duration.zero);
    active--;
    if (id == '0') throw StateError('Unavailable');
    return null;
  }
}

class Gallery extends MediaController {
  Gallery([int limit = 10]) : super(type: RequestType.image, mediaCount: limit);
  PermissionState permission = PermissionState.authorized;
  final calls = <int>[];
  bool fail = false;
  final delayed = Completer<List<AssetEntity>>();
  @override
  Future<PermissionState> requestAccess(RequestType filter) async => permission;
  @override
  Future<List<AssetPathEntity>> listAlbums(RequestType filter) async => [
        AssetPathEntity(id: 'a', name: 'All', type: filter),
        AssetPathEntity(id: 'b', name: 'Trips', type: filter),
      ];
  @override
  Future<List<AssetEntity>> loadPage(AssetPathEntity path, int index) async {
    calls.add(index);
    if (fail) throw StateError('Offline');
    if (path.type == RequestType.video) return delayed.future;
    if (path.id == 'b') return [Asset('2'), Asset('1')];
    if (index == 21) return [];
    return List.generate(50, (i) => Asset('${index * 49 + i}'));
  }
}

class Camera extends CameraControllerX {
  final permission = Completer<bool>();
  bool discovered = false;
  @override
  Future<bool> requestCameraPermission() => permission.future;
  @override
  Future<List<CameraDescription>> discover() async {
    discovered = true;
    return [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final state in PermissionState.values) {
    test('library access $state', () async {
      final c = Gallery()..permission = state;
      await c.reload();
      expect(c.loading, isFalse);
      final allowed = state == PermissionState.authorized ||
          state == PermissionState.limited;
      expect(c.items.isNotEmpty, allowed);
      expect(c.calls.length, allowed ? 1 : 0);
      expect(c.error == null, allowed);
      expect(c.access, state);
    });
  }
  for (final limit in [2, 12]) {
    test('limit $limit, deselect, replace and switch to single', () async {
      final c = Gallery(limit)..toggleMulti();
      await c.reload();
      for (final item in c.items.take(limit)) {
        expect(c.select(item), isTrue);
      }
      expect(c.select(c.items[limit]), isFalse);
      c.select(c.items.first);
      expect(c.select(c.items[limit]), isTrue);
      expect(c.selected, c.items.skip(1).take(limit).toList());
      c.toggleMulti();
      c.select(c.items.first);
      c.select(c.items.last);
      expect(c.preview, c.items.last);
      expect(c.selected, isEmpty);
      expect(c.items.any((i) => i.isSelected), isFalse);
    });
  }
  test('overlapping pages, retry same cursor, bounded failed thumbnails',
      () async {
    final c = Gallery();
    Asset.peak = 0;
    await c.reload();
    expect(c.items.first.thumbnail, isNull);
    c.fail = true;
    await c.fetch();
    expect(c.error, isNotNull);
    expect(c.loading, isFalse);
    expect(c.items.length, 50);
    c.fail = false;
    for (int i = 0; i < 21; i++) {
      await Future.wait([c.fetch(), c.fetch()]);
    }
    expect(c.calls, [0, 1, ...List.generate(21, (i) => i + 1)]);
    expect(c.hasMore, isFalse);
    expect(c.items.length, 1030);
    expect(c.items.map((e) => e.id).toSet().length, 1030);
    expect(Asset.peak, 4);
    expect(c.error, isNull);
  });
  test('stale filter and overlapping albums keep tap order per picker',
      () async {
    final c = Gallery()..toggleMulti();
    final old = c.reload(filter: RequestType.video);
    await Future<void>.delayed(Duration.zero);
    await c.reload(filter: RequestType.image);
    c.select(c.items[1]);
    await c.reload(path: c.albums.last);
    c.select(c.items.first);
    c.delayed.complete([Asset('stale', type: AssetType.video)]);
    await old;
    expect(c.items.map((e) => e.id), ['2', '1']);
    expect(c.selected.map((e) => e.id), ['1', '2']);
    expect(c.items.last.isSelected, isTrue);
    expect(Gallery().selected, isEmpty);
    c.select(c.items.last);
    expect(c.selected.single.id, '2');
  });
  test('closed camera ignores permission success and never discovers',
      () async {
    final c = Camera();
    final opened = c.open();
    await Future<void>.delayed(Duration.zero);
    c.onDelete();
    c.permission.complete(true);
    await opened;
    expect(c.discovered, isFalse);
    expect(c.ready.value, isFalse);
  });
  test('missing lens is recoverable', () async {
    final c = Camera()..permission.complete(true);
    await c.open();
    expect(c.error.value, contains('No camera'));
    c.switchCamera();
    c.onDelete();
  });
}
