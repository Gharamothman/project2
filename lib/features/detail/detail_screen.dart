
// ═══════════════════════════════════════════════════════════════
// DetailScreen
//
// يستقبل:
//   - assetId   : ID الصورة/الفيديو اللي ضُغط عليها
//   - allItems  : كل قائمة الـ MediaItem (الصور والفيديوهات)
//                 عشان نقدر نتنقل بالسوايب يمين/يسار
//
// السوايب يعمل بـ PageView.builder:
//   - كل صفحة = صورة أو فيديو
//   - نبدأ على الـ index تبع الصورة المضغوطة
//   - لما تتغير الصفحة نوقف الفيديو القديم ونهيئ الجديد
// ═══════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

import '../../core/constants/app_colors.dart';
import '../../data/models/media_item.dart';
import '../albums/providers/album_provider.dart';
import '../albums/widgets/choose_album_dialog.dart';
import 'widgets/detail_options_sheet.dart';

class DetailScreen extends ConsumerStatefulWidget {
  final String assetId;
  final List<MediaItem> allItems;

  const DetailScreen({
    super.key,
    required this.assetId,
    required this.allItems,
  });

  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  late final PageController _pageCtrl;
  late int _currentIndex;

  bool _uiVisible = true;
  final Map<int, _VideoState> _videoStates = {};

  MediaItem get _current => widget.allItems[_currentIndex];

  @override
  void initState() {
    super.initState();

    _currentIndex = widget.allItems.indexWhere(
          (item) => item.id == widget.assetId,
    );

    if (_currentIndex < 0) {
      _currentIndex = 0;
    }

    _pageCtrl = PageController(initialPage: _currentIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareVideoAt(_currentIndex);
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();

    for (final videoState in _videoStates.values) {
      videoState.chewie?.dispose();
      videoState.player.dispose();
    }

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    super.dispose();
  }

  Future<void> _prepareVideoAt(int index) async {
    if (index < 0 || index >= widget.allItems.length) return;

    final item = widget.allItems[index];

    if (!item.isVideo) return;
    if (_videoStates.containsKey(index)) return;

    final file = await item.asset.originFile;

    if (file == null || !mounted) return;

    final player = VideoPlayerController.file(file);
    await player.initialize();

    final chewie = ChewieController(
      videoPlayerController: player,
      autoPlay: false,
      looping: false,
      aspectRatio: item.asset.width / item.asset.height,
      materialProgressColors: ChewieProgressColors(
        playedColor: AppColors.mintAccent,
        handleColor: AppColors.mintAccent,
        backgroundColor: Colors.white24,
        bufferedColor: Colors.white38,
      ),
    );

    if (!mounted) return;

    setState(() {
      _videoStates[index] = _VideoState(
        player: player,
        chewie: chewie,
      );
    });
  }

  void _onPageChanged(int newIndex) {
    final oldVideoState = _videoStates[_currentIndex];
    oldVideoState?.player.pause();

    setState(() {
      _currentIndex = newIndex;
    });

    _prepareVideoAt(newIndex);
    _prepareVideoAt(newIndex + 1);
    _prepareVideoAt(newIndex - 1);
  }

  void _toggleUI() {
    setState(() {
      _uiVisible = !_uiVisible;
    });

    if (_uiVisible) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    }
  }

  Future<void> _showOptions() async {
    final action = await showDetailOptionsSheet(context: context);

    if (!mounted || action == null) return;

    switch (action) {
      case DetailOptionAction.info:
      // لاحقًا: عرض معلومات الملف
        break;

      case DetailOptionAction.ocr:
      // لاحقًا: استخراج النص
        break;

      case DetailOptionAction.addToAlbum:
        await _addCurrentAssetToAlbum();
        break;

      case DetailOptionAction.moveToAlbum:
      // لاحقًا: نقل إلى ألبوم
        break;
    }
  }

  Future<void> _addCurrentAssetToAlbum() async {
    final album = await showChooseAlbumDialog(
      context: context,
    );

    if (album == null) return;

    await ref.read(albumControllerProvider.notifier).addAssetToAlbum(
      albumId: album.id,
      assetId: _current.id,
    );

    if (!mounted) return;

    final albumState = ref.read(albumControllerProvider);

    if (albumState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(albumState.error!)),
      );

      ref.read(albumControllerProvider.notifier).clearError();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت إضافة الصورة إلى "${album.name}"'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: _uiVisible
          ? AppBar(
        backgroundColor: Colors.black.withOpacity(0.55),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _current.asset.title ?? '',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${_currentIndex + 1} / ${widget.allItems.length}',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.white54,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.more_vert,
              color: Colors.white,
            ),
            onPressed: _showOptions,
          ),
        ],
      )
          : null,
      body: PageView.builder(
        controller: _pageCtrl,
        onPageChanged: _onPageChanged,
        itemCount: widget.allItems.length,
        itemBuilder: (context, index) {
          final item = widget.allItems[index];

          if (item.isVideo) {
            return _VideoPage(
              item: item,
              videoState: _videoStates[index],
              onTap: _toggleUI,
            );
          }

          return _ImagePage(
            item: item,
            onTap: _toggleUI,
          );
        },
      ),
      bottomNavigationBar: _uiVisible
          ? _BottomToolbar(item: _current)
          : null,
    );
  }
}

class _ImagePage extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap;

  const _ImagePage({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5.0,
          boundaryMargin: const EdgeInsets.all(double.infinity),
          child: Image(
            image: AssetEntityImageProvider(
              item.asset,
              isOriginal: true,
            ),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;

              return Stack(
                alignment: Alignment.center,
                children: [
                  Image(
                    image: AssetEntityImageProvider(
                      item.asset,
                      isOriginal: false,
                      thumbnailSize: const ThumbnailSize.square(600),
                    ),
                    fit: BoxFit.contain,
                  ),
                  CircularProgressIndicator(
                    value: progress.expectedTotalBytes != null
                        ? progress.cumulativeBytesLoaded /
                        progress.expectedTotalBytes!
                        : null,
                    color: AppColors.mintAccent,
                    strokeWidth: 2,
                  ),
                ],
              );
            },
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white38,
                size: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoPage extends StatelessWidget {
  final MediaItem item;
  final _VideoState? videoState;
  final VoidCallback onTap;

  const _VideoPage({
    required this.item,
    required this.videoState,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (videoState == null) {
      return GestureDetector(
        onTap: onTap,
        child: const Center(
          child: CircularProgressIndicator(
            color: AppColors.mintAccent,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: AspectRatio(
          aspectRatio: item.asset.width / item.asset.height,
          child: Chewie(controller: videoState!.chewie!),
        ),
      ),
    );
  }
}

class _VideoState {
  final VideoPlayerController player;
  final ChewieController? chewie;

  _VideoState({
    required this.player,
    this.chewie,
  });
}

class _BottomToolbar extends StatelessWidget {
  final MediaItem item;

  const _BottomToolbar({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.7),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 8,
        top: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Btn(
            icon: Icons.edit_outlined,
            label: 'Edit',
            onTap: () {},
          ),
          _Btn(
            icon: Icons.share_outlined,
            label: 'Share',
            onTap: () {},
          ),
          _Btn(
            icon: Icons.lock_outline,
            label: 'Secure',
            onTap: () {},
          ),
          _Btn(
            icon: Icons.delete_outline,
            label: 'Delete',
            onTap: () {},
            color: AppColors.errorRed,
          ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _Btn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}