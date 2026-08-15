import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../services/ai/ocr_service.dart';

class OcrScreen extends StatefulWidget {
  final String assetId;

  const OcrScreen({super.key, required this.assetId});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  AssetEntity? _asset;
  String _text = '';
  String _status = 'يقرأ العربية والإنجليزية داخل الصورة…';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _extract();
  }

  Future<void> _extract() async {
    setState(() => _loading = true);
    try {
      final asset = await AssetEntity.fromId(widget.assetId);
      final file = await asset?.file;
      if (asset == null || file == null) throw StateError('الصورة غير متاحة');
      final result = await OcrService.instance.extractCombinedText(
        file.path,
        runArabic: true,
      );
      if (!mounted) return;
      setState(() {
        _asset = asset;
        _text = result.text;
        _status = result.text.isEmpty
            ? 'لم نجد نصًا واضحًا. جرّب صورة أقرب أو أوضح.'
            : 'اكتمل OCR المحلي: ${result.scripts.join(' + ')}';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'تعذر OCR: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نسخ النص')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xfff4f6fb),
        appBar: AppBar(
          backgroundColor: AppColors.navyDeep,
          foregroundColor: Colors.white,
          title: const Text('OCR عربي + إنجليزي'),
          actions: [
            if (_text.isNotEmpty)
              IconButton(onPressed: _copy, tooltip: 'نسخ', icon: const Icon(Icons.copy)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_asset != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 210,
                  child: AssetEntityImage(
                    _asset!,
                    isOriginal: false,
                    thumbnailSize: const ThumbnailSize(800, 600),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (_loading) const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(_status),
            const SizedBox(height: 14),
            if (_text.isNotEmpty)
              SelectableText(
                _text,
                style: const TextStyle(fontSize: 17, height: 1.8),
              ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _loading ? null : _extract,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة القراءة'),
            ),
          ],
        ),
      ),
    );
  }
}
