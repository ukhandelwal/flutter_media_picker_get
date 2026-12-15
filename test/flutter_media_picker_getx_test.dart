import 'dart:typed_data';
import 'package:flutter_media_picker_getx/src/model/media_item.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:photo_manager/photo_manager.dart';

class FakeAsset extends Fake implements AssetEntity {
  final bytes = Uint8List(10);
  final requests = <ThumbnailSize>[];

  @override
  Future<Uint8List?> thumbnailDataWithSize(
    ThumbnailSize size, {
    ThumbnailFormat format = ThumbnailFormat.jpeg,
    int quality = 100,
    dynamic progressHandler,
    dynamic cancelToken,
    int frame = 0,
  }) async {
    requests.add(size);
    return bytes;
  }
}

void main() {
  group('MediaItem', () {
    late FakeAsset asset;
    late MediaItem mediaItem;

    setUp(() {
      asset = FakeAsset();
      mediaItem = MediaItem(
        id: 'test_id',
        type: MediaType.image,
        isSelected: false,
        assetEntity: asset,
      );
    });

    test('should initialize MediaItem with correct properties', () {
      expect(mediaItem.id, 'test_id');
      expect(mediaItem.type, MediaType.image);
      expect(mediaItem.isSelected, isFalse);
      expect(mediaItem.thumbnail, isNull);
    });

    test('loadThumbnail should fetch thumbnail data if not loaded', () async {
      await mediaItem.loadThumbnail(size: 200);
      expect(mediaItem.thumbnail, same(asset.bytes));
      expect(asset.requests, [const ThumbnailSize(200, 200)]);
    });

    test('loadThumbnail should not fetch thumbnail data if already loaded',
        () async {
      // Set thumbnail data manually
      mediaItem.thumbnail = Uint8List(10);

      // Call loadThumbnail and verify it does not fetch new data
      await mediaItem.loadThumbnail(size: 200);
      expect(asset.requests, isEmpty);
    });

    test('MediaItem equality based on id and type', () {
      final mediaItem1 = MediaItem(
        id: 'test_id_1',
        type: MediaType.image,
        isSelected: false,
        assetEntity: asset,
      );

      final mediaItem2 = MediaItem(
        id: 'test_id_1',
        type: MediaType.image,
        isSelected: true, // Different selection status should not matter
        assetEntity: asset,
      );

      final mediaItem3 = MediaItem(
        id: 'test_id_2',
        type: MediaType.video,
        isSelected: false,
        assetEntity: asset,
      );

      // Equality check
      expect(mediaItem1 == mediaItem2, isTrue);
      expect(mediaItem1 == mediaItem3, isFalse);
    });

    test('hashCode should be consistent with equality', () {
      final mediaItem1 = MediaItem(
        id: 'test_id',
        type: MediaType.image,
        isSelected: false,
        assetEntity: asset,
      );

      final mediaItem2 = MediaItem(
        id: 'test_id',
        type: MediaType.image,
        isSelected: true,
        assetEntity: asset,
      );

      expect(mediaItem1.hashCode, mediaItem2.hashCode);
    });
  });
}
