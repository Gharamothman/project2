import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/ios_ui.dart';
import '../../services/indexing_service.dart';
import 'indexing_providers.dart';

// ═══════════════════════════════════════════════════════════════
// تنظيم الصور والألبومات الذكية.
//
// فهرسة ObjectBox + كشف المكرّر شغّالين من نسخة الفريق.
// ألبومات الأشخاص الحقيقية مربوطة بمحرك الوجوه المدموج من v2.1.1.
// الوصف التلقائي ما زال خيار واجهة ولم نربطه بمودل في هذه النسخة.
// ═══════════════════════════════════════════════════════════════

class SmartAlbumsScreen extends ConsumerStatefulWidget {
  const SmartAlbumsScreen({super.key});

  @override
  ConsumerState<SmartAlbumsScreen> createState() => _SmartAlbumsScreenState();
}

class _SmartAlbumsScreenState extends ConsumerState<SmartAlbumsScreen> {
  bool _autoSort = true;
  bool _autoCaption = false;
  bool _faceGrouping = true;

  /// إجمالي صور الجهاز — لعرض "X من Y محلّلة".
  int _totalPhotos = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final n = await ref.read(indexingServiceProvider).totalPhotoCount();
      if (mounted) setState(() => _totalPhotos = n);
    });
  }

  /// فحص يدوي — أسرع من التلقائي لأن المستخدم مستنّي النتيجة.
  Future<void> _startScan() async {
    await ref.read(indexingServiceProvider).indexLibrary();
  }

  /// بطاقة الفهرسة.
  ///
  /// الفهرسة تلقائية بالخلفية، بس منخلّي زر يدوي لأن التلقائية
  /// بطيئة عن قصد (استراحة 120ms بين الدفعات حتى ما تزاحم
  /// المستخدم). الزر بيشتغل بأقصى سرعة لما المستخدم مستعجل —
  /// وبيظهر **فقط** لما يكون في صور باقية فعلًا.
  Widget _buildIndexCard() {
    final progress = ref.watch(indexProgressProvider).valueOrNull ??
        const IndexProgress();
    final analyzed = ref.read(indexingServiceProvider).analyzedCount;
    final remaining = (_totalPhotos - analyzed).clamp(0, 1 << 30);

    return IosCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.mintAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.navyDeep, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Analyze library',
                        style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      progress.running
                          ? 'Analyzing ${progress.done} of ${progress.total}…'
                          : _totalPhotos > 0
                              ? '$analyzed of $_totalPhotos photos analyzed'
                              : 'Runs automatically in the background',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              progress.running
                  ? TextButton(
                      onPressed: () =>
                          ref.read(indexingServiceProvider).cancel(),
                      child: const Text('Stop',
                          style: TextStyle(
                              color: AppColors.errorRed, fontSize: 13)),
                    )
                  // ما في داعي للزر لما يكون كل شي محلّل
                  : remaining == 0
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.mintAccent, size: 24)
                      : ElevatedButton(
                          onPressed: _startScan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navyDeep,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          ),
                          child: Text('Finish $remaining',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13)),
                        ),
            ],
          ),
          if (progress.running) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 5,
                backgroundColor: kIosSeparator,
                valueColor: const AlwaysStoppedAnimation(AppColors.mintAccent),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: kIosGroupedBg,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              const IosLargeTitle(
                title: 'Smart Albums',
                subtitle: 'People, duplicates, sorting and captions',
              ),

              // ── حالة الفهرسة الحقيقية ─────────────────────────
              _buildIndexCard(),

              // ── الأشخاص ───────────────────────────────────────
              IosSectionHeader('People',
                  trailing: GestureDetector(
                    onTap: () => context.push(AppRoutes.people),
                    child: const Text('See all',
                        style: TextStyle(
                            color: AppColors.skyBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  )),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IosCard(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
                  child: IosRow(
                    icon: Icons.face_retouching_natural_rounded,
                    iconBg: AppColors.skyBlue,
                    title: 'Real people albums',
                    subtitle: 'Local face grouping • albums appear after 3 photos',
                    showDivider: false,
                    onTap: () => context.push(AppRoutes.people),
                  ),
                ),
              ),

              // ── أدوات التنظيم ─────────────────────────────────
              const IosSectionHeader('Organization'),
              IosCard(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
                child: Column(
                  children: [
                    IosRow(
                      icon: Icons.copy_all_rounded,
                      iconBg: AppColors.errorRed,
                      title: 'Duplicate photos',
                      subtitle: 'Find and remove similar copies',
                      trailing: const IosBadge('12', color: AppColors.errorRed),
                      onTap: () => context.push(AppRoutes.duplicates),
                    ),
                    IosRow(
                      icon: Icons.face_retouching_natural_rounded,
                      iconBg: AppColors.skyBlue,
                      title: 'Face detection',
                      subtitle: 'Group photos by person automatically',
                      trailing: IosSwitch(
                        value: _faceGrouping,
                        onChanged: (v) => setState(() => _faceGrouping = v),
                      ),
                    ),
                    IosRow(
                      icon: Icons.sort_rounded,
                      iconBg: AppColors.navyDeep,
                      title: 'Auto sorting',
                      subtitle: 'Sort by date, place and content',
                      trailing: IosSwitch(
                        value: _autoSort,
                        onChanged: (v) => setState(() => _autoSort = v),
                      ),
                    ),
                    IosRow(
                      icon: Icons.subtitles_outlined,
                      iconBg: AppColors.mintAccent,
                      title: 'Auto captions',
                      subtitle: 'Generate a text description of each photo',
                      showDivider: false,
                      trailing: IosSwitch(
                        value: _autoCaption,
                        onChanged: (v) => setState(() => _autoCaption = v),
                      ),
                    ),
                  ],
                ),
              ),

              // ── ألبومات ذكية مقترحة ───────────────────────────
              const IosSectionHeader('Suggested albums'),
              SizedBox(
                height: 146,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: const [
                    _SmartAlbumCard(
                        icon: Icons.landscape_outlined,
                        label: 'Nature',
                        count: 48,
                        color: Color(0xFF34C759)),
                    _SmartAlbumCard(
                        icon: Icons.description_outlined,
                        label: 'Documents',
                        count: 21,
                        color: Color(0xFF2D5F9E)),
                    _SmartAlbumCard(
                        icon: Icons.restaurant_outlined,
                        label: 'Food',
                        count: 15,
                        color: Color(0xFFFF9500)),
                    _SmartAlbumCard(
                        icon: Icons.pets_outlined,
                        label: 'Pets',
                        count: 9,
                        color: Color(0xFFAF52DE)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonBubble extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;
  const _PersonBubble({
    required this.name,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 76,
          margin: const EdgeInsets.only(right: 12),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.navyDeep, AppColors.skyBlue],
                  ),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.person_rounded,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(height: 6),
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              Text('$count',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
}

class _SmartAlbumCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  const _SmartAlbumCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: 122,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kIosSeparator),
        ),
        // spaceBetween بدل Spacer + mainAxisSize.min على النصوص
        // حتى ما يصير تجاوز 1 بكسل مع اختلاف ارتفاع الخطوط بين الأجهزة
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14.5,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text('$count photos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      );
}
