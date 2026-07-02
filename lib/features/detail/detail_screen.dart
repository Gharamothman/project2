import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/router/app_router.dart';
import '../../data/models/media_item.dart';
import '../selection/selection_actions.dart';
import '../favorites/favorites_controller.dart';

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
class DetailScreen extends ConsumerStatefulWidget {
  final String assetId;
  final List<MediaItem> allItems; // القائمة الكاملة للسوايب

  const DetailScreen({
    super.key,
    required this.assetId,
    required this.allItems,
  });

  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  late PageController _pageCtrl;
  late int _currentIndex;
  bool _uiVisible = true;
  bool _isZoomed = false;

  // نخزن VideoController لكل فيديو تم تهيئته
  // Key = index في القائمة
  final Map<int, _VideoState> _videoStates = {};

  @override
  void initState() {
    super.initState();

    // نجد index الصورة المضغوطة في القائمة
    _currentIndex = widget.allItems
        .indexWhere((item) => item.id == widget.assetId);

    // إذا ما لقيناها نبدأ من 0
    if (_currentIndex < 0) _currentIndex = 0;

    _pageCtrl = PageController(initialPage: _currentIndex);

    // هيئ الفيديو الأول إذا كان فيديو
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareVideoAt(_currentIndex);
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    // نتخلص من كل الـ video controllers
    for (final vs in _videoStates.values) {
      vs.chewie?.dispose();
      vs.player.dispose();
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ─────────────────────────────────────────
  // تهيئة فيديو بـ index معين
  // نسبق ونهيئ الفيديو التالي/السابق أيضاً (prefetch)
  // ─────────────────────────────────────────
  Future<void> _prepareVideoAt(int index) async {
    final item = widget.allItems[index];
    if (!item.isVideo) return;
    if (_videoStates.containsKey(index)) return; // مهيأ مسبقاً

    final file = await item.asset.originFile;
    if (file == null || !mounted) return;

    final player = VideoPlayerController.file(file);
    await player.initialize();

    final chewie = ChewieController(
      videoPlayerController: player,
      autoPlay: false, // لا يشتغل تلقائي — فقط لما يكون الصفحة الحالية
      looping: false,
      aspectRatio: item.asset.width / item.asset.height,
      materialProgressColors: ChewieProgressColors(
        playedColor: AppColors.mintAccent,
        handleColor: AppColors.mintAccent,
        backgroundColor: Colors.white24,
        bufferedColor: Colors.white38,
      ),
    );

    if (mounted) {
      setState(() {
        _videoStates[index] = _VideoState(player: player, chewie: chewie);
      });
    }
  }

  // ─────────────────────────────────────────
  // لما تتغير الصفحة بالسوايب
  // ─────────────────────────────────────────
  void _onPageChanged(int newIndex) {
    // وقّف الفيديو السابق
    final oldVs = _videoStates[_currentIndex];
    oldVs?.player.pause();

    setState(() => _currentIndex = newIndex);

    // هيئ الفيديو الجديد إذا كان فيديو
    _prepareVideoAt(newIndex);

    // prefetch: هيئ الفيديو التالي والسابق مسبقاً
    if (newIndex + 1 < widget.allItems.length) {
      _prepareVideoAt(newIndex + 1);
    }
    if (newIndex - 1 >= 0) {
      _prepareVideoAt(newIndex - 1);
    }
  }

  void _toggleUI() {
    setState(() => _uiVisible = !_uiVisible);
    if (_uiVisible) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    }
  }

  MediaItem get _current => widget.allItems[_currentIndex];

  Future<void> _shareCurrent() async {
    await SelectionActions.share([_current]);
  }

  Future<void> _deleteCurrent() async {
    final deleted = await SelectionActions.delete([_current]);
    if (deleted.isNotEmpty && mounted) context.pop();
  }

  void _editCurrent() => context.push(AppRoutes.editing, extra: _current.id);

  @override
  Widget build(BuildContext context) {
    final isFav = ref.watch(favoritesProvider).contains(_current.id);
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
              style: const TextStyle(fontSize: 14, color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              // عرض الموضع: "12 / 240"
              '${_currentIndex + 1} / ${widget.allItems.length}',
              style: const TextStyle(
                  fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Favorite',
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? AppColors.errorRed : Colors.white,
            ),
            onPressed: () =>
                ref.read(favoritesProvider.notifier).toggle(_current.id),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: _showOptions,
          ),
        ],
      )
          : null,
      body: PageView.builder(
        controller: _pageCtrl,
        onPageChanged: _onPageChanged,
        // وقت ما تكون الصورة مكبّرة نوقف تبديل الصفحات حتى السحب يحرّك الصورة.
        physics: _isZoomed
            ? const NeverScrollableScrollPhysics()
            : const PageScrollPhysics(),
        itemCount: widget.allItems.length,
        itemBuilder: (context, index) {
          final item = widget.allItems[index];
          return item.isVideo
              ? _VideoPage(
            item: item,
            videoState: _videoStates[index],
            isActive: index == _currentIndex,
            onTap: _toggleUI,
          )
              : _ImagePage(
                  item: item,
                  onTap: _toggleUI,
                  onZoomChanged: (z) {
                    if (z != _isZoomed) setState(() => _isZoomed = z);
                  },
                );
        },
      ),
      bottomNavigationBar: _uiVisible
          ? _BottomToolbar(
              item: _current,
              onEdit: _editCurrent,
              onShare: _shareCurrent,
              onDelete: _deleteCurrent,
            )
          : null,
    );
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C2B3A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _OptionsSheet(item: _current),
    );
  }
}

// ─────────────────────────────────────────
// صفحة صورة واحدة
// ─────────────────────────────────────────
class _ImagePage extends StatefulWidget {
  final MediaItem item;
  final VoidCallback onTap;
  final ValueChanged<bool>? onZoomChanged;
  const _ImagePage(
      {required this.item, required this.onTap, this.onZoomChanged});

  @override
  State<_ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<_ImagePage>
    with SingleTickerProviderStateMixin {
  final TransformationController _tc = TransformationController();
  late final AnimationController _animCtrl;
  Animation<Matrix4>? _anim;
  TapDownDetails? _doubleTapDetails;
  bool _lastZoomed = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
        if (_anim != null) _tc.value = _anim!.value;
      });
    _tc.addListener(_onTransform);
  }

  // نبلّغ الأب لمّا تتغيّر حالة التكبير (عشان يوقف/يرجّع تبديل الصفحات).
  void _onTransform() {
    final zoomed = _tc.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _lastZoomed) {
      _lastZoomed = zoomed;
      widget.onZoomChanged?.call(zoomed);
    }
  }

  @override
  void dispose() {
    _tc.removeListener(_onTransform);
    _animCtrl.dispose();
    _tc.dispose();
    super.dispose();
  }

  // دبل-تاب: يكبّر نحو نقطة اللمس أو يرجّع للوضع الطبيعي — بحركة سلسة.
  void _handleDoubleTap() {
    final bool isZoomed = _tc.value.getMaxScaleOnAxis() > 1.05;
    final Matrix4 end;
    if (isZoomed) {
      end = Matrix4.identity();
    } else {
      const double scale = 2.8;
      final Offset pos = _doubleTapDetails?.localPosition ?? Offset.zero;
      end = Matrix4.identity()
        ..translate(-pos.dx * (scale - 1), -pos.dy * (scale - 1))
        ..scale(scale);
    }
    _anim = Matrix4Tween(begin: _tc.value, end: end).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic),
    );
    _animCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTapDown: (d) => _doubleTapDetails = d,
      onDoubleTap: _handleDoubleTap,
      child: Center(
        child: InteractiveViewer(
          transformationController: _tc,
          minScale: 1.0,
          maxScale: 6.0,
          // هامش يسمح بالتحريك المريح لكل أجزاء الصورة المكبّرة.
          boundaryMargin: const EdgeInsets.all(64),
          child: Image(
            image: AssetEntityImageProvider(
              widget.item.asset,
              isOriginal: true, // جودة كاملة في التفاصيل
            ),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Image(
                    image: AssetEntityImageProvider(
                      widget.item.asset,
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
              child: Icon(Icons.broken_image_outlined,
                  color: Colors.white38, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// صفحة فيديو واحد
// ─────────────────────────────────────────
class _VideoPage extends StatelessWidget {
  final MediaItem item;
  final _VideoState? videoState; // null = لسا بيتهيأ
  final bool isActive;
  final VoidCallback onTap;

  const _VideoPage({
    required this.item,
    required this.videoState,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // لسا بيتحمل
    if (videoState == null) {
      return GestureDetector(
        onTap: onTap,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.mintAccent),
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

// ─────────────────────────────────────────
// Model داخلي لحالة الفيديو
// ─────────────────────────────────────────
class _VideoState {
  final VideoPlayerController player;
  final ChewieController? chewie;
  _VideoState({required this.player, this.chewie});
}

// ─────────────────────────────────────────
// Bottom Toolbar
// ─────────────────────────────────────────
class _BottomToolbar extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onEdit;
  final VoidCallback onShare;
  final VoidCallback onDelete;
  const _BottomToolbar({
    required this.item,
    required this.onEdit,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black87],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // التعديل للصور فقط
          if (!item.isVideo)
            _Btn(icon: Icons.tune_rounded, label: 'Edit', onTap: onEdit),
          _Btn(icon: Icons.ios_share_rounded, label: 'Share', onTap: onShare),
          _Btn(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              onTap: onDelete,
              color: AppColors.errorRed),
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
  const _Btn(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.color = Colors.white});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 5),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

// ─────────────────────────────────────────
// Options Sheet
// ─────────────────────────────────────────
class _OptionsSheet extends StatelessWidget {
  final MediaItem item;
  const _OptionsSheet({required this.item});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSizes.lg),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 36, height: 4,
          decoration: BoxDecoration(color: Colors.white24,
              borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 20),
      _Opt(icon: Icons.info_outline,    label: 'File Info',         onTap: () {}),
      _Opt(icon: Icons.text_fields,     label: 'Extract Text (OCR)',onTap: () {}),
      _Opt(icon: Icons.drive_file_move_outline, label: 'Move to Album', onTap: () {}),
    ]),
  );
}

class _Opt extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _Opt({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: Colors.white70),
    title: Text(label, style: const TextStyle(color: Colors.white)),
    onTap: () { Navigator.pop(context); onTap(); },
  );
}
//
// // زر Secure في detail — يضيف/يشيل من المجلد السري
// class _SecureBtn extends ConsumerWidget {
//   final MediaItem item;
//   const _SecureBtn({required this.item});
//
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final repo = SecureRepo(ref.read(objectBoxProvider));
//     final isSecure = repo.isSecure(item.id);
//
//     return GestureDetector(
//       onTap: () {
//         if (isSecure) {
//           repo.removeFile(item.id);
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Removed from Secure Folder')),
//           );
//         } else {
//           repo.addFile(item.id);
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Added to Secure Folder')),
//           );
//         }
//       },
//       child: Column(mainAxisSize: MainAxisSize.min, children: [
//         Icon(
//           isSecure ? Icons.lock_rounded : Icons.lock_outline,
//           color: isSecure ? AppColors.mintAccent : Colors.white,
//           size: 24,
//         ),
//         const SizedBox(height: 4),
//         Text(
//           isSecure ? 'Secured' : 'Secure',
//           style: TextStyle(
//             color: isSecure ? AppColors.mintAccent : Colors.white,
//             fontSize: 11, fontWeight: FontWeight.w500,
//           ),
//         ),
//       ]),
//     );
//   }
// }
