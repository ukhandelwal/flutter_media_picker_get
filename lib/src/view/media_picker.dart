import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../enum/selection_enum.dart';
import '../model/media_item.dart';
import '../controller/media_controller.dart';
import 'camera_screen.dart';
import 'media_preview.dart';

/// A customizable media picker widget that supports single and multi-selection
/// of images and videos.
class MediaPicker extends StatefulWidget {
  /// The maximum number of media items that can be selected.
  final int mediaCount;

  /// Whether to enable camera access within the picker.
  final bool cameraEnable;

  /// Whether to allow selecting multiple media items at once.
  final bool multiSelection;

  /// The specific type of media to filter for (Images, Videos, or MultiMedia).
  final SelectionEnum selection;

  /// Callback function triggered when the user confirms their selection.
  /// Returns either a [MediaItem] or a [List<MediaItem>].
  final void Function({required dynamic value}) onPressedConfirm;

  /// Optional custom title for the picker's AppBar.
  final String? title;

  /// Fixed column count. By default the grid adapts to available width.
  final int? columns;

  /// Overrides the inherited theme for this picker.
  final ThemeData? theme;

  /// Creates a [MediaPicker].
  const MediaPicker({
    super.key,
    this.mediaCount = 10,
    this.cameraEnable = false,
    this.multiSelection = false,
    this.selection = SelectionEnum.Images,
    required this.onPressedConfirm,
    this.title,
    this.columns,
    this.theme,
  }) : assert(columns == null || columns > 0);

  @override
  State<MediaPicker> createState() => _MediaPickerState();
}

class _MediaPickerState extends State<MediaPicker> {
  late final MediaController controller;
  RequestType get filter => switch (widget.selection) {
        SelectionEnum.Images => RequestType.image,
        SelectionEnum.Videos => RequestType.video,
        SelectionEnum.MultiMedia => RequestType.common,
      };

  @override
  void initState() {
    super.initState();
    controller = MediaController(type: filter, mediaCount: widget.mediaCount)
      ..onStart();
  }

  @override
  void didUpdateWidget(MediaPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    controller.mediaCount = widget.mediaCount;
    if (controller.selected.length > controller.mediaCount ||
        oldWidget.selection != widget.selection) {
      controller.clear();
    }
    if (!widget.multiSelection && controller.multi) controller.toggleMulti();
    if (oldWidget.selection != widget.selection) {
      controller.reload(filter: filter);
    }
  }

  @override
  void dispose() {
    controller.onDelete();
    super.dispose();
  }

  Future<void> camera(BuildContext context) async {
    final theme = Theme.of(context);
    final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => Theme(data: theme, child: const CameraScreenNew()),
        ));
    if (mounted && saved == true) await controller.reload();
  }

  void select(BuildContext context, MediaItem item) {
    if (controller.select(item)) {
      if (!controller.multi && controller.scroll.hasClients) {
        controller.scroll.jumpTo(0);
      }
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text('Select up to ${controller.mediaCount} items.')));
    }
  }

  void showPreview(MediaItem item) {
    controller.showPreview(item);
    if (controller.scroll.hasClients) controller.scroll.jumpTo(0);
  }

  String get title =>
      widget.title ??
      switch (widget.selection) {
        SelectionEnum.Images => 'Choose photos',
        SelectionEnum.Videos => 'Choose videos',
        SelectionEnum.MultiMedia => 'Choose media',
      };

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: widget.theme ?? Theme.of(context),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => buildPicker(context),
      ),
    );
  }

  Widget buildPicker(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preview = controller.preview;
    final showInlinePreview =
        controller.previewVisible && (ModalRoute.isCurrentOf(context) ?? true);
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(title,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700)),
        actions: [
          if (widget.cameraEnable)
            IconButton(
              tooltip: 'Camera',
              onPressed: () => camera(context),
              icon: const Icon(Icons.camera_alt),
            ),
          if (widget.multiSelection)
            IconButton(
              tooltip: controller.multi
                  ? 'Switch to single selection'
                  : 'Select multiple',
              isSelected: controller.multi,
              style: IconButton.styleFrom(
                backgroundColor:
                    controller.multi ? colors.primaryContainer : null,
                foregroundColor:
                    controller.multi ? colors.onPrimaryContainer : null,
              ),
              selectedIcon: const Icon(Icons.checklist_rounded),
              onPressed: controller.toggleMulti,
              icon: const Icon(Icons.select_all),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          controls(context),
          Expanded(child: LayoutBuilder(builder: (context, constraints) {
            final columns = widget.columns ??
                (constraints.maxWidth / 124).round().clamp(2, 8);
            return CustomScrollView(
              controller: controller.scroll,
              slivers: [
                if (preview != null && showInlinePreview)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    sliver: SliverToBoxAdapter(
                        child: MediaPreview(
                      key: ValueKey(preview.id),
                      item: preview,
                      onClose: controller.hidePreview,
                    )),
                  ),
                if (controller.access == PermissionState.limited)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    sliver: SliverToBoxAdapter(child: accessNotice(context)),
                  ),
                if (controller.items.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            tile(context, controller.items[index], index),
                        childCount: controller.items.length,
                      ),
                    ),
                  ),
                if (controller.loading)
                  const SliverToBoxAdapter(
                      child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                        child: CircularProgressIndicator(
                            semanticsLabel: 'Loading media')),
                  ))
                else if (controller.error != null || controller.items.isEmpty)
                  SliverFillRemaining(
                      hasScrollBody: false, child: status(context))
                else if (controller.hasMore)
                  SliverToBoxAdapter(
                      child: TextButton(
                    onPressed: controller.fetch,
                    child: const Text('Load more'),
                  )),
                SliverToBoxAdapter(
                    child:
                        SizedBox(height: MediaQuery.paddingOf(context).bottom)),
              ],
            );
          })),
        ]),
      ),
      bottomNavigationBar: controller.multi || preview != null
          ? selectionBar(context, preview)
          : null,
    );
  }

  Widget controls(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelStyle = theme.textTheme.labelLarge;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle?.fontSize ?? 14) *
            (labelStyle?.height ?? 1.4);
    final controlHeight =
        (labelHeight + 16).clamp(48.0, double.infinity).toDouble();
    Widget album({bool compact = false}) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: PopupMenuButton<AssetPathEntity>(
              tooltip: 'Choose album',
              enabled: controller.albums.isNotEmpty,
              position: PopupMenuPosition.under,
              constraints: const BoxConstraints(
                  minWidth: 152, maxWidth: 208, maxHeight: 248),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (album) => controller.reload(path: album),
              itemBuilder: (_) => [
                for (final album in controller.albums)
                  PopupMenuItem(
                    value: album,
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Semantics(
                      selected: controller.album == album,
                      child: Row(children: [
                        Expanded(
                            child: Text(album.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium)),
                        if (controller.album == album) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.check_rounded,
                              size: 16, color: colors.primary),
                        ],
                      ]),
                    ),
                  ),
              ],
              child: Container(
                height: controlHeight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (!compact) ...[
                    Icon(Icons.photo_library_outlined,
                        size: 16, color: colors.primary),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                      child: Text(controller.album?.name ?? 'Library',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: labelStyle)),
                  const SizedBox(width: 5),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ]),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: LayoutBuilder(builder: (context, constraints) {
        if (widget.selection != SelectionEnum.MultiMedia) return album();
        final availableWidth = constraints.maxWidth;
        final albumWidth = (availableWidth * .32).clamp(0.0, 190.0).toDouble();
        return Row(children: [
          SizedBox(
            width: albumWidth,
            child: album(compact: availableWidth < 370),
          ),
          const SizedBox(width: 8),
          Expanded(
              child:
                  SizedBox(height: controlHeight, child: filterBar(context))),
        ]);
      }),
    );
  }

  Widget filterBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const filters = {
      'All': RequestType.common,
      'Images': RequestType.image,
      'Videos': RequestType.video,
    };
    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final entry in filters.entries)
            Expanded(
                child: Semantics(
              selected: controller.type == entry.value,
              child: TextButton(
                onPressed: () {
                  if (controller.type != entry.value) {
                    controller.reload(filter: entry.value);
                  }
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11)),
                  backgroundColor: controller.type == entry.value
                      ? colors.primaryContainer
                      : null,
                  foregroundColor: controller.type == entry.value
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
                child: Text(entry.key,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            )),
        ]),
      ),
    );
  }

  Widget accessNotice(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        dense: true,
        textColor: colors.onSecondaryContainer,
        iconColor: colors.onSecondaryContainer,
        leading: const Icon(Icons.lock_outline_rounded),
        title: const Text('Limited library access'),
        trailing: IconButton(
          tooltip: 'Refresh access',
          onPressed: () => controller.reload(),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ),
    );
  }

  Widget status(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final error = controller.error;
    return Center(
        child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          child: Icon(
              error == null ? Icons.photo_library_outlined : Icons.info_outline,
              size: 26),
        ),
        const SizedBox(height: 12),
        Text(error ?? 'No media available',
            textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        TextButton(
          onPressed:
              error == null ? () => controller.reload() : controller.fetch,
          child: Text(error == null ? 'Refresh' : 'Retry'),
        ),
      ]),
    ));
  }

  Widget selectionBar(BuildContext context, MediaItem? current) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected =
        controller.multi ? controller.selected : [if (current != null) current];
    final canConfirm = selected.isNotEmpty;
    final count =
        controller.multi ? '${selected.length}/${controller.mediaCount}' : '1';
    final actionStyle = TextButton.styleFrom(
      foregroundColor: colors.onSurfaceVariant,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                Semantics(
                  excludeSemantics: true,
                  label: controller.multi
                      ? '${selected.length} of ${controller.mediaCount} selected'
                      : '1 selected',
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Text(count,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w700,
                          )),
                      Text('selected',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          )),
                    ],
                  ),
                ),
                Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
                  if (canConfirm)
                    Tooltip(
                      message: 'Clear selection',
                      excludeFromSemantics: true,
                      child: TextButton(
                        onPressed: controller.clear,
                        style: actionStyle,
                        child: Text(controller.multi ? 'Clear all' : 'Clear'),
                      ),
                    ),
                  TextButton(
                    onPressed: canConfirm
                        ? () => widget.onPressedConfirm(
                            value:
                                controller.multi ? selected.toList() : current)
                        : null,
                    style: actionStyle,
                    child: const Text('Done', textAlign: TextAlign.center),
                  ),
                ]),
              ]),
          if (canConfirm)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: selected.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 2),
                  itemBuilder: (context, index) => selectionThumbnail(
                    context,
                    selected[index],
                    index + 1,
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget selectionThumbnail(BuildContext context, MediaItem item, int order) {
    final colors = Theme.of(context).colorScheme;
    final showing = controller.previewVisible && controller.preview == item;
    final label = 'Preview selection $order';
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: showing
          ? BorderSide(color: colors.primary, width: 2)
          : BorderSide.none,
    );
    return SizedBox(
      width: 74,
      child: Stack(children: [
        PositionedDirectional(
          start: 0,
          bottom: 0,
          child: Tooltip(
            message: label,
            excludeFromSemantics: true,
            child: Semantics(
              button: true,
              selected: showing,
              label: label,
              child: Material(
                color: colors.surfaceContainerHighest,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showPreview(item),
                  child: SizedBox.square(
                    dimension: 64,
                    child: thumbnail(context, item.thumbnail),
                  ),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: IconButton(
            tooltip: 'Remove selected item $order',
            style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size.square(40),
                maximumSize: const Size.square(40)),
            onPressed: () => controller.removeSelection(item),
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            alignment: AlignmentDirectional.topEnd,
            padding: const EdgeInsetsDirectional.only(top: 1, end: 1),
            icon: Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: colors.inverseSurface,
                shape: BoxShape.circle,
                border:
                    Border.all(color: colors.surfaceContainerLow, width: 1.5),
              ),
              child: Icon(Icons.close_rounded,
                  size: 13, color: colors.onInverseSurface),
            ),
          ),
        ),
      ]),
    );
  }

  Widget tile(BuildContext context, MediaItem item, int index) {
    final colors = Theme.of(context).colorScheme;
    final order = controller.selected.indexOf(item) + 1;
    final active = controller.multi ? order > 0 : item == controller.preview;
    final video = item.type == MediaType.video;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return Semantics(
      key: ValueKey('tile-$index'),
      button: true,
      selected: active,
      label:
          '${video ? 'Video' : 'Image'} ${index + 1}${order > 0 ? ', selection $order' : ''}',
      child: Material(
        color: colors.surfaceContainerHighest,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          thumbnail(context, item.thumbnail),
          if (active)
            DecoratedBox(
                decoration: ShapeDecoration(
              color: colors.primary.withAlpha(31),
              shape: shape.copyWith(
                  side: BorderSide(color: colors.primary, width: 3)),
            )),
          if (video)
            const PositionedDirectional(
              bottom: 6,
              start: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: Colors.black54, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(Icons.play_arrow_rounded,
                      size: 16, color: Colors.white),
                ),
              ),
            ),
          if (controller.multi || active)
            PositionedDirectional(
              top: 6,
              end: 6,
              child: orderBadge(context, order, checked: active),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: () => select(context, item)),
          ),
        ]),
      ),
    );
  }

  Widget orderBadge(BuildContext context, int order, {bool checked = true}) {
    final colors = Theme.of(context).colorScheme;
    const size = 25.0;
    return ExcludeSemantics(
        child: Container(
      constraints: const BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: checked ? colors.surface : Colors.white70),
        color: checked ? colors.primary : Colors.black45,
      ),
      alignment: Alignment.center,
      child: order > 0
          ? Text('$order',
              style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700))
          : checked
              ? Icon(Icons.check_rounded, size: 15, color: colors.onPrimary)
              : null,
    ));
  }

  Widget thumbnail(BuildContext context, Uint8List? bytes) {
    final colors = Theme.of(context).colorScheme;
    final missing = Icon(Icons.broken_image_outlined,
        size: 22, color: colors.onSurfaceVariant);
    if (bytes == null || bytes.isEmpty) return missing;
    return Image.memory(bytes,
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => missing);
  }
}
