import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

class OcrExtraction {
  final String text;
  final List<String> scripts;
  final bool arabicAttempted;

  const OcrExtraction({
    required this.text,
    required this.scripts,
    required this.arabicAttempted,
  });

  static const empty = OcrExtraction(
    text: '',
    scripts: [],
    arabicAttempted: false,
  );
}

class OcrService {
  OcrService._();
  static final OcrService instance = OcrService._();

  final _latinRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  Future<void> _ocrTail = Future<void>.value();

  Future<String?> extractText(String imagePath) async {
    final extraction = await extractCombinedText(imagePath);
    return extraction.text.isEmpty ? null : extraction.text;
  }

  Future<OcrExtraction> extractCombinedText(
    String imagePath, {
    bool runArabic = false,
  }) {
    final turn = Completer<void>();
    final previous = _ocrTail;
    _ocrTail = turn.future;
    return previous.then((_) async {
      try {
        return await _extractCombinedText(imagePath, runArabic: runArabic);
      } finally {
        turn.complete();
      }
    });
  }

  Future<OcrExtraction> _extractCombinedText(
    String imagePath, {
    required bool runArabic,
  }) async {
    final pieces = <String>[];
    final scripts = <String>[];

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await _latinRecognizer.processImage(inputImage);
      final value = result.text.trim();
      if (value.isNotEmpty) {
        pieces.add(value);
        scripts.add('latin');
      }
    } catch (error) {
      debugPrint('PixMind Latin OCR error: $error');
    }

    if (runArabic) {
      try {
        final arabic = (await TesseractOcr.extractText(
          imagePath,
          config: const OCRConfig(
            language: 'ara',
            engine: OCREngine.tesseract,
          ),
        ))
            .trim();
        if (_containsArabic(arabic)) {
          pieces.add(arabic);
          scripts.add('arabic');
        }
      } catch (error) {
        // Arabic OCR is an enhancement. A single unsupported/corrupt image
        // must not discard YOLO, metadata, Latin OCR or face results.
        debugPrint('PixMind Arabic OCR error: $error');
      }
    }

    return OcrExtraction(
      text: _deduplicate(pieces),
      scripts: scripts,
      arabicAttempted: runArabic,
    );
  }

  Future<List<TextBlock>> extractTextBlocks(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await _latinRecognizer.processImage(inputImage);
      return result.blocks;
    } catch (_) {
      return [];
    }
  }

  bool shouldRunArabic({
    required String? title,
    required List<String> scenes,
  }) {
    final source = '${title ?? ''} ${scenes.join(' ')}'.toLowerCase();
    const textHints = [
      'screenshot',
      'screen',
      'document',
      'paper',
      'receipt',
      'invoice',
      'book',
      'poster',
      'menu',
      'sign',
      'text',
      'writing',
    ];
    return textHints.any(source.contains);
  }

  bool _containsArabic(String value) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(value);

  String _deduplicate(List<String> values) {
    final lines = <String>[];
    final seen = <String>{};
    for (final value in values) {
      for (final rawLine in value.split(RegExp(r'[\r\n]+'))) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;
        final key = line.toLowerCase();
        if (seen.add(key)) lines.add(line);
      }
    }
    return lines.join('\n');
  }

  String analyzeSentiment(String text) {
    final lower = text.toLowerCase();
    const positiveWords = [
      'happy', 'love', 'great', 'amazing', 'wonderful', 'excellent',
      'سعيد', 'جميل', 'رائع', 'ممتاز', 'محبة', 'حب', 'بديع',
    ];
    const negativeWords = [
      'sad', 'hate', 'terrible', 'awful', 'bad', 'worst',
      'حزين', 'كره', 'سيء', 'فظيع', 'رديء', 'مريع',
    ];
    final positive = positiveWords.where(lower.contains).length;
    final negative = negativeWords.where(lower.contains).length;
    if (positive > negative) return 'positive';
    if (negative > positive) return 'negative';
    return 'neutral';
  }

  void dispose() => _latinRecognizer.close();
}
