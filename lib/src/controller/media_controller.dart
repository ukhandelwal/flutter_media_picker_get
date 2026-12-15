import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';

import '../model/media_item.dart';

/// A single picker's library, page cursor and ordered selection.
class MediaController extends GetxController {
  MediaController({required this.type, required this.mediaCount});

  RequestType type;
  int mediaCount;
  PermissionState? access;
  final scroll = ScrollController();
  final items = <MediaItem>[];
  final _ids = <String>{};
  final selected = <MediaItem>[];
  MediaItem? preview;
  bool previewVisible = false;
  bool multi = false;
  bool loading = false;
  bool hasMore = true;
  String? error;
  List<AssetPathEntity> albums = [];
  AssetPathEntity? album;
  int page = 0;
  int _generation = 0;
  static const pageSize = 50;

  // Share four workers across generations, including in-flight stale reads.
  final _workers = List.generate(4, (_) => Future<void>.value());

  @override
  void onInit() {
    super.onInit();
    scroll.addListener(_onScroll);
    reload();
  }

  void _onScroll() {
    if (scroll.position.extentAfter < 300 && error == null) fetch();
  }

  Future<PermissionState> requestAccess(RequestType filter) =>
      PhotoManager.requestPermissionExtend(
        requestOption: PermissionRequestOption(
          androidPermission:
              AndroidPermission(type: filter, mediaLocation: false),
        ),
      );

  Future<List<AssetPathEntity>> listAlbums(RequestType filter) =>
      PhotoManager.getAssetPathList(
          type: filter,
          filterOption: FilterOptionGroup(
            orders: [
              const OrderOption(type: OrderOptionType.createDate, asc: false)
            ],
          ));

  Future<List<AssetEntity>> loadPage(AssetPathEntity path, int index) =>
      path.getAssetListPaged(page: index, size: pageSize);

  Future<void> reload({RequestType? filter, AssetPathEntity? path}) {
    if (isClosed) return Future.value();
    if (scroll.hasClients) scroll.jumpTo(0);
    _generation++;
    type = filter ?? type;
    album = path ?? album;
    if (path == null) albums = [];
    items.clear();
    _ids.clear();
    page = 0;
    loading = false;
    hasMore = true;
    return fetch();
  }

  Future<void> fetch() async {
    if (isClosed || loading || !hasMore) return;
    final generation = _generation;
    bool stale() => isClosed || generation != _generation;
    loading = true;
    error = null;
    update();
    try {
      if (albums.isEmpty) {
        final state = await requestAccess(type);
        if (stale()) return;
        access = state;
        if (!state.hasAccess) {
          clear();
          error = 'Allow library access in Settings, then retry.';
          return;
        }
        final paths = await listAlbums(type);
        if (stale()) return;
        albums = paths;
        album = paths.firstWhereOrNull((p) => p.id == album?.id) ??
            paths.firstWhereOrNull((p) => p.isAll) ??
            paths.firstOrNull;
      }
      final path = album;
      if (path == null) {
        hasMore = false;
        return;
      }
      final assets = await loadPage(path, page);
      if (stale()) return;
      final batch = <String, MediaItem>{};
      for (final asset in assets) {
        if (_ids.contains(asset.id) || batch.containsKey(asset.id)) continue;
        if (asset.type != AssetType.image && asset.type != AssetType.video) {
          continue;
        }
        batch[asset.id] = selected.firstWhereOrNull((m) => m.id == asset.id) ??
            MediaItem(
                id: asset.id,
                type: asset.type == AssetType.video
                    ? MediaType.video
                    : MediaType.image,
                assetEntity: asset);
      }
      final queue = batch.values.iterator;
      for (var i = 0; i < _workers.length; i++) {
        _workers[i] = _workers[i].then((_) async {
          while (!stale() && queue.moveNext()) {
            try {
              await queue.current.loadThumbnail();
            } catch (_) {
              // Leave the tile selectable with a placeholder.
            }
          }
        });
      }
      await Future.wait(_workers);
      if (stale()) return;
      _ids.addAll(batch.keys);
      items.addAll(batch.values);
      hasMore = assets.length == pageSize;
      page++;
    } catch (_) {
      if (!stale()) error = 'Could not load media.';
    } finally {
      if (!stale()) {
        loading = false;
        update();
      }
    }
  }

  void clear() {
    for (final item in selected) {
      item.isSelected = false;
    }
    selected.clear();
    preview = null;
    previewVisible = false;
    update();
  }

  void toggleMulti() {
    multi = !multi;
    clear();
  }

  void showPreview(MediaItem item) {
    preview = item;
    previewVisible = true;
    update();
  }

  void hidePreview() {
    previewVisible = false;
    update();
  }

  bool removeSelection(MediaItem item) {
    if (!multi) {
      if (preview != item) return false;
      clear();
      return true;
    }
    if (!selected.remove(item)) return false;
    item.isSelected = false;
    if (preview == item) {
      preview = selected.lastOrNull;
      previewVisible = false;
    }
    update();
    return true;
  }

  bool select(MediaItem item) {
    if (!multi) {
      showPreview(item);
      return true;
    }
    if (removeSelection(item)) return true;
    if (selected.length >= mediaCount) return false;
    selected.add(item);
    item.isSelected = true;
    preview = item;
    previewVisible = false;
    update();
    return true;
  }

  @override
  void onClose() {
    scroll.dispose();
    super.onClose();
  }
}
