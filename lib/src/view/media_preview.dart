import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

import '../model/media_item.dart';

/// Each keyed preview owns its own asynchronous work and player.
class MediaPreview extends StatefulWidget {
  const MediaPreview({super.key, required this.item, required this.onClose});
  final MediaItem item;
  final VoidCallback onClose;

  @override
  State<MediaPreview> createState() => _MediaPreviewState();
}

class _MediaPreviewState extends State<MediaPreview>
    with WidgetsBindingObserver {
  VideoPlayerController? player;
  late final Future<Uint8List?> content;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    content = load();
  }

  Future<Uint8List?> load() async {
    final asset = widget.item.assetEntity;
    if (widget.item.type == MediaType.image) {
      return asset.thumbnailDataWithSize(const ThumbnailSize(960, 960));
    }
    final file = await asset.file;
    if (!mounted || file == null) return null;
    final video = player = VideoPlayerController.file(file);
    await video.initialize();
    return null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) player?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const missing = Center(
        child:
            Text('Preview unavailable', style: TextStyle(color: Colors.white)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * .31)
                .clamp(96.0, 340.0)
                .toDouble(),
            child: ColoredBox(
                color: const Color(0xFF151517),
                child: Stack(fit: StackFit.expand, children: [
                  FutureBuilder<Uint8List?>(
                      future: content,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                              child: CircularProgressIndicator(
                                  semanticsLabel: 'Loading preview'));
                        }
                        if (snapshot.hasError) return missing;
                        final video = player;
                        if (video != null && video.value.isInitialized) {
                          return Center(
                              child: AspectRatio(
                                  aspectRatio: video.value.aspectRatio,
                                  child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        VideoPlayer(video),
                                        ValueListenableBuilder(
                                            valueListenable: video,
                                            builder: (_, value, __) =>
                                                IconButton.filled(
                                                    tooltip: value.isPlaying
                                                        ? 'Pause'
                                                        : 'Play',
                                                    onPressed: value.isPlaying
                                                        ? video.pause
                                                        : video.play,
                                                    icon: Icon(value.isPlaying
                                                        ? Icons.pause
                                                        : Icons.play_arrow))),
                                      ])));
                        }
                        final bytes = snapshot.data;
                        if (bytes == null || bytes.isEmpty) return missing;
                        return Image.memory(bytes,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => missing);
                      }),
                  Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filled(
                          tooltip: 'Close preview',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close_rounded))),
                ]))));
  }
}
