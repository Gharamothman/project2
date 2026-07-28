import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/ios_ui.dart';
import '../../data/models/media_item.dart';
import '../albums/indexing_providers.dart';

// ═══════════════════════════════════════════════════════════════
// Smart Search — UI only (search logic not implemented yet).
//
// The app UI is always English. The AR/EN toggle picks the
// language the USER types or speaks in — not the interface.
//
// Voice: audio stays audio when matching video soundtracks,
// and is transcribed to text when matching photos.
// ═══════════════════════════════════════════════════════════════

enum SearchMethod { text, image, ocr, color, voice }

enum SearchMode { general, precise }

/// Language of the query itself (speech locale + text matching).
enum QueryLang { arabic, english }

enum SearchScope { photos, videos, all }

enum VoiceState { idle, recording, transcribing, done }

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _transcript = TextEditingController();

  SearchMethod _method = SearchMethod.text;
  SearchMode _mode = SearchMode.general;
  QueryLang _lang = QueryLang.arabic;
  SearchScope _scope = SearchScope.all;
  bool _useOcr = true;
  Color? _pickedColor;

  // ── نتائج البحث باللون (شغّالة فعليًا) ──────────────────────
  List<MediaItem> _results = [];
  bool _searching = false;

  /// البحث باللون — بيقرأ من الألوان السائدة المفهرسة مسبقًا،
  /// فالنتيجة فورية بدون إعادة تحليل.
  ///
  /// نوع البحث بيتحكّم بمدى التسامح: "عام" بيوسّع النتائج،
  /// و"دقيق" بيرجّع الأقرب للّون المطلوب فقط.
  Future<void> _searchByColor(Color color) async {
    setState(() {
      _searching = true;
      _results = [];
    });

    final svc = ref.read(indexingServiceProvider);
    final maxDistance = _mode == SearchMode.general ? 0.32 : 0.14;
    final rows = svc.searchByColor(
      // ignore: deprecated_member_use — نحتاج قيمة ARGB الخام للمقارنة
      color.value,
      maxDistance: maxDistance,
    );

    final items = <MediaItem>[];
    for (final r in rows.take(60)) {
      final asset = await AssetEntity.fromId(r.assetId);
      if (asset != null) items.add(MediaItem.fromAsset(asset));
    }

    if (!mounted) return;
    setState(() {
      _results = items;
      _searching = false;
    });
  }

  // ── Voice recording state ──────────────────────────────────
  VoiceState _voice = VoiceState.idle;
  Timer? _timer;
  int _seconds = 0;

  static const _colorSwatches = [
    Color(0xFFE24B4A), Color(0xFFFF9500), Color(0xFFFFCC00),
    Color(0xFF34C759), Color(0xFF0FDFAF), Color(0xFF2D5F9E),
    Color(0xFF5856D6), Color(0xFFAF52DE), Color(0xFF8E8E93),
    Color(0xFF1A1A2E), Colors.white, Color(0xFF8B5A2B),
  ];

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _transcript.dispose();
    super.dispose();
  }

  String get _langLabel => _lang == QueryLang.arabic ? 'العربية' : 'English';

  // ── Voice flow: idle → recording → transcribing → done ─────
  void _toggleRecording() {
    if (_voice == VoiceState.recording) {
      _stopRecording();
    } else {
      _startRecording();
    }
  }

  void _startRecording() {
    setState(() {
      _method = SearchMethod.voice;
      _voice = VoiceState.recording;
      _seconds = 0;
      _transcript.clear();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  void _stopRecording() {
    _timer?.cancel();
    setState(() => _voice = VoiceState.transcribing);
    // محاكاة زمن التحويل لصوت→نص (المنطق الفعلي لسا ما تنفّذ)
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _voice = VoiceState.done;
        _transcript.text = '';
      });
    });
  }

  void _resetVoice() {
    _timer?.cancel();
    setState(() {
      _voice = VoiceState.idle;
      _seconds = 0;
      _transcript.clear();
    });
  }

  String get _timeLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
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
                title: 'Smart Search',
                subtitle: 'Search by text, image, color or voice',
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IosSearchField(
                  controller: _controller,
                  hint: _hintForMethod,
                  listening: _voice == VoiceState.recording,
                  onMic: _toggleRecording,
                ),
              ),

              const IosSectionHeader('Search by'),
              _buildMethodRow(),

              // ── Query language (NOT the app language) ────────
              const IosSectionHeader('Query language'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IosSegmented<QueryLang>(
                  value: _lang,
                  segments: const {
                    QueryLang.arabic: 'العربية',
                    QueryLang.english: 'English',
                  },
                  onChanged: (l) => setState(() => _lang = l),
                ),
              ),

              // ── Scope ────────────────────────────────────────
              const IosSectionHeader('Search in'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IosSegmented<SearchScope>(
                  value: _scope,
                  segments: const {
                    SearchScope.photos: 'Photos',
                    SearchScope.videos: 'Videos',
                    SearchScope.all: 'All',
                  },
                  onChanged: (s) => setState(() => _scope = s),
                ),
              ),

              // ── Mode ─────────────────────────────────────────
              const IosSectionHeader('Search mode'),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IosSegmented<SearchMode>(
                      value: _mode,
                      segments: const {
                        SearchMode.general: 'General',
                        SearchMode.precise: 'Precise',
                      },
                      onChanged: (m) => setState(() => _mode = m),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _mode == SearchMode.general
                          ? 'Broader results — includes near matches'
                          : 'Narrow, more detailed results',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),

              if (_method == SearchMethod.color) _buildColorPicker(),
              if (_method == SearchMethod.image) _buildImagePicker(),
              if (_method == SearchMethod.voice) _buildVoicePanel(),

              const IosSectionHeader('OCR'),
              IosCard(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
                child: IosRow(
                  icon: Icons.text_fields_rounded,
                  iconBg: AppColors.skyBlue,
                  title: 'Search text inside images',
                  subtitle: 'Extract text from photos while searching',
                  showDivider: false,
                  trailing: IosSwitch(
                    value: _useOcr,
                    onChanged: (v) => setState(() => _useOcr = v),
                  ),
                ),
              ),

              IosSectionHeader(
                  _results.isEmpty ? 'Results' : 'Results (${_results.length})'),
              _buildResults(),
            ],
          ),
        ),
      ),
    );
  }

  String get _hintForMethod {
    switch (_method) {
      case SearchMethod.text:
        return 'Search a word or phrase…';
      case SearchMethod.ocr:
        return 'Search text inside photos…';
      case SearchMethod.voice:
        return 'Tap the mic to speak…';
      default:
        return 'Search…';
    }
  }

  Widget _buildMethodRow() {
    const items = {
      SearchMethod.text: (Icons.short_text_rounded, 'Text'),
      SearchMethod.image: (Icons.image_outlined, 'Image'),
      SearchMethod.ocr: (Icons.document_scanner_outlined, 'OCR'),
      SearchMethod.color: (Icons.palette_outlined, 'Color'),
      SearchMethod.voice: (Icons.mic_none_rounded, 'Voice'),
    };

    return SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: items.entries.map((e) {
          final active = e.key == _method;
          final (icon, label) = e.value;
          return GestureDetector(
            onTap: () => setState(() => _method = e.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              width: 78,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: active ? AppColors.navyDeep : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: active ? AppColors.navyDeep : kIosSeparator),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon,
                      color: active ? AppColors.mintAccent : AppColors.navyDeep,
                      size: 24),
                  const SizedBox(height: 7),
                  Text(label,
                      style: TextStyle(
                        color: active ? Colors.white : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      )),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildColorPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IosSectionHeader('Pick a color'),
        IosCard(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _colorSwatches.map((c) {
              final active = c == _pickedColor;
              return GestureDetector(
                onTap: () {
                  setState(() => _pickedColor = c);
                  _searchByColor(c);
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? AppColors.navyDeep : kIosSeparator,
                      width: active ? 3 : 1,
                    ),
                  ),
                  child: active
                      ? Icon(Icons.check_rounded,
                          size: 20,
                          color: c.computeLuminance() > 0.6
                              ? Colors.black
                              : Colors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const IosSectionHeader('Search by image'),
        const IosCard(
          child: DottedPlaceholder(
            icon: Icons.add_photo_alternate_outlined,
            label: 'Pick an image to find similar ones',
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════
  // Voice panel — explicit start/stop with a visible timer,
  // then an editable transcript before searching.
  // ═════════════════════════════════════════════════════════════
  Widget _buildVoicePanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IosSectionHeader('Voice search',
            trailing: _voice == VoiceState.idle
                ? null
                : GestureDetector(
                    onTap: _resetVoice,
                    child: const Text('Reset',
                        style: TextStyle(
                            color: AppColors.skyBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  )),
        IosCard(
          child: Column(
            children: [
              _buildVoiceStatus(),
              const SizedBox(height: 14),

              // زر التسجيل — واضح إنه ابدأ / إيقاف
              GestureDetector(
                onTap: _voice == VoiceState.transcribing
                    ? null
                    : _toggleRecording,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: _voice == VoiceState.recording
                        ? AppColors.errorRed
                        : AppColors.navyDeep,
                    shape: BoxShape.circle,
                    boxShadow: _voice == VoiceState.recording
                        ? [
                            BoxShadow(
                              color:
                                  AppColors.errorRed.withValues(alpha: 0.35),
                              blurRadius: 18,
                              spreadRadius: 4,
                            )
                          ]
                        : null,
                  ),
                  child: Icon(
                    _voice == VoiceState.recording
                        ? Icons.stop_rounded
                        : Icons.mic_rounded,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _voice == VoiceState.recording
                    ? 'Tap to stop'
                    : _voice == VoiceState.transcribing
                        ? 'Please wait…'
                        : 'Tap to start recording',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12.5),
              ),

              // النص المحوّل — قابل للتعديل قبل البحث
              if (_voice == VoiceState.done) ...[
                const SizedBox(height: 16),
                const Divider(height: 1, color: kIosSeparator),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Transcript ($_langHintStatic)',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary)),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _transcript,
                  maxLines: 2,
                  textDirection: _lang == QueryLang.arabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'Your speech will appear here',
                    filled: true,
                    fillColor: const Color(0xFFF4F5F8),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: kIosSeparator),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: kIosSeparator),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.skyBlue.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 15, color: AppColors.skyBlue),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _scope == SearchScope.videos
                            ? 'Audio is matched against video soundtracks.'
                            : 'Speech is converted to text, then matched '
                                'against photos.',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const _langHintStatic = 'editable';

  Widget _buildVoiceStatus() {
    switch (_voice) {
      case VoiceState.recording:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                  color: AppColors.errorRed, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            const Text('Recording',
                style: TextStyle(
                    color: AppColors.errorRed,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
            const SizedBox(width: 10),
            Text(_timeLabel,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ],
        );
      case VoiceState.transcribing:
        return const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.navyDeep),
            ),
            SizedBox(width: 10),
            Text('Converting speech to text…',
                style: TextStyle(
                    color: AppColors.textSecondary, fontSize: 13.5)),
          ],
        );
      case VoiceState.done:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 16, color: AppColors.mintAccent),
            const SizedBox(width: 7),
            Text('Recorded $_timeLabel',
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600)),
          ],
        );
      case VoiceState.idle:
        return Text('Speaking in $_langLabel',
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 13));
    }
  }

  /// النتائج — شبكة صور حقيقية للبحث باللون، وحالة فارغة لغيره.
  Widget _buildResults() {
    if (_searching) {
      return const IosCard(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
            child: CircularProgressIndicator(color: AppColors.navyDeep)),
      );
    }
    if (_results.isEmpty) return _buildEmptyResults();

    return IosCard(
      padding: const EdgeInsets.all(6),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemCount: _results.length,
        itemBuilder: (_, i) {
          final item = _results[i];
          return GestureDetector(
            onTap: () => context.push(AppRoutes.detail,
                extra: {'id': item.id, 'items': _results}),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image(
                image: AssetEntityImageProvider(
                  item.asset,
                  isOriginal: false,
                  thumbnailSize: const ThumbnailSize.square(200),
                ),
                fit: BoxFit.cover,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyResults() => IosCard(
        padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 16),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.navyDeep.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_rounded,
                  size: 30, color: AppColors.navyDeep.withValues(alpha: 0.5)),
            ),
            const SizedBox(height: 14),
            const Text(
              'Start a search to see results',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
}

/// Empty picking area with a dashed-looking border.
class DottedPlaceholder extends StatelessWidget {
  final IconData icon;
  final String label;
  const DottedPlaceholder({
    super.key,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Container(
        height: 128,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.navyDeep.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.navyDeep.withValues(alpha: 0.18), width: 1.4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: AppColors.navyDeep),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
            ),
          ],
        ),
      );
}
