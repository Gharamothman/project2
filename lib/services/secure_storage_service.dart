import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:photo_manager/photo_manager.dart';
import 'package:image/image.dart' as img;
import '../data/database/objectbox/entities.dart';

// ═══════════════════════════════════════════════════════════════
// SecureStorageService — المنطق الفيزيائي للمجلد السري
//
// المبدأ:
//   مجلد السيكيور = /data/user/0/com.pixmind/files/secure/
//   فيه ملف .nomedia → Android يتجاهله كلياً
//
// لما نضيف صورة:
//   1. نجلب الملف الأصلي من photo_manager
//   2. ننسخه للمجلد السري
//   3. نولّد thumbnail مصغر للـ grid
//   4. نحذف الأصل من الجهاز
//   5. نخزن SecureFile في ObjectBox
//
// لما نرجع صورة:
//   1. ننسخها لـ DCIM/PixMind/
//   2. photo_manager يعيد scan
//   3. نحذفها من مجلد السيكيور
//   4. نحذف SecureFile من ObjectBox
// ═══════════════════════════════════════════════════════════════
class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  // مجلد السيكيور (يُهيَّأ مرة وحدة)
  Directory? _secureDir;
  Directory? _thumbsDir;

  // ─────────────────────────────────────────
  // init — ننشئ المجلد و.nomedia إذا ما موجودين
  // نستدعيه مرة وحدة عند فتح التطبيق
  // ─────────────────────────────────────────
  Future<void> init() async {
    final appDir = await getApplicationDocumentsDirectory();

    _secureDir = Directory(p.join(appDir.path, 'secure'));
    _thumbsDir = Directory(p.join(appDir.path, 'secure', '.thumbs'));

    // ننشئ المجلدات إذا ما موجودة
    if (!await _secureDir!.exists()) {
      await _secureDir!.create(recursive: true);
    }
    if (!await _thumbsDir!.exists()) {
      await _thumbsDir!.create(recursive: true);
    }

    // .nomedia = يخلي Android يتجاهل المجلد كلياً
    // أي gallery app أو media scanner لن يرى الملفات
    final nomedia = File(p.join(_secureDir!.path, '.nomedia'));
    if (!await nomedia.exists()) {
      await nomedia.create();
    }
  }

  Directory get secureDir {
    assert(_secureDir != null, 'Call init() first');
    return _secureDir!;
  }

  // ─────────────────────────────────────────
  // addAsset — نقل صورة/فيديو للمجلد السري
  //
  // يرجع: SecureFile جاهز للحفظ في ObjectBox
  //        أو null إذا فشلت العملية
  // ─────────────────────────────────────────
  Future<SecureFile?> addAsset(AssetEntity asset) async {
    assert(_secureDir != null, 'Call init() first');

    try {
      // 1. جلب الملف الأصلي
      final originFile = await asset.originFile;
      if (originFile == null) return null;

      // 2. نختار اسم فريد للملف في المجلد السري
      //    نستخدم timestamp + اسم أصلي
      final ext = p.extension(originFile.path);
      final safeName =
          '${DateTime.now().millisecondsSinceEpoch}_${asset.id}$ext';
      final destPath = p.join(_secureDir!.path, safeName);

      // 3. ننسخ الملف للمجلد السري
      await originFile.copy(destPath);

      // 4. نولّد thumbnail مصغر (200x200) للعرض في الـ grid
      //    بدون thumbnail رح يكون بطيء جداً لأنه سيحاول
      //    يقرأ الملف الكبير كل مرة
      String? thumbPath;
      if (asset.type == AssetType.image) {
        thumbPath = await _generateThumbnail(destPath, asset.id);
      } else if (asset.type == AssetType.video) {
        // للفيديو نجلب أول frame من photo_manager
        thumbPath = await _generateVideoThumbnail(asset);
      }

      // 5. نحذف الأصل من الجهاز
      //    هاد هو الخطوة اللي تخلي الصورة تختفي من المعرض
      await PhotoManager.editor.deleteWithIds([asset.id]);

      // 6. نرجع SecureFile جاهز للحفظ في ObjectBox
      return SecureFile(
        originalAssetId: asset.id,
        securePath: destPath,
        originalName: asset.title ?? safeName,
        mimeType: asset.type == AssetType.video ? 'video' : 'image',
        thumbnailPath: thumbPath,
        width: asset.width,
        height: asset.height,
        duration: asset.videoDuration.inSeconds,
        addedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  // ─────────────────────────────────────────
  // restoreFile — إرجاع ملف للمعرض العام
  //
  // يرجع: true إذا نجح، false إذا فشل
  // ─────────────────────────────────────────
  Future<bool> restoreFile(SecureFile secureFile) async {
    try {
      final sourceFile = File(secureFile.securePath);
      if (!await sourceFile.exists()) return false;

      // نحدد مجلد الوجهة حسب نوع الملف
      final ext = p.extension(secureFile.securePath);
      final destFileName =
          '${DateTime.now().millisecondsSinceEpoch}$ext';

      // نحفظ في DCIM/PixMind/ عشان يظهر في المعرض
      final result = await PhotoManager.editor.saveImageWithPath(
        secureFile.securePath,
        title: secureFile.originalName,
      );

      if (result == null) return false;

      // نحذف من المجلد السري
      await _deleteSecureFile(secureFile);

      return true;
    } catch (e) {
      return false;
    }
  }

  // ─────────────────────────────────────────
  // deleteFile — حذف نهائي من المجلد السري
  // ─────────────────────────────────────────
  Future<void> deleteFile(SecureFile secureFile) async {
    await _deleteSecureFile(secureFile);
  }

  Future<void> _deleteSecureFile(SecureFile secureFile) async {
    // نحذف الملف الأصلي
    final f = File(secureFile.securePath);
    if (await f.exists()) await f.delete();

    // نحذف الـ thumbnail
    if (secureFile.thumbnailPath != null) {
      final t = File(secureFile.thumbnailPath!);
      if (await t.exists()) await t.delete();
    }
  }

  // ─────────────────────────────────────────
  // _generateThumbnail — نولّد صورة مصغرة 200x200
  // نخزنها في مجلد .thumbs المخفي
  // ─────────────────────────────────────────
  Future<String?> _generateThumbnail(String imagePath, String id) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) return null;

      // نصغّر لـ 200x200
      final thumb = img.copyResizeCropSquare(image, size: 200);
      final thumbBytes = img.encodeJpg(thumb, quality: 75);

      final thumbPath = p.join(_thumbsDir!.path, '$id.jpg');
      await File(thumbPath).writeAsBytes(thumbBytes);
      return thumbPath;
    } catch (_) {
      return null;
    }
  }

  // للفيديو نجلب thumbnail من photo_manager قبل الحذف
  Future<String?> _generateVideoThumbnail(AssetEntity asset) async {
    try {
      final thumbData = await asset.thumbnailDataWithSize(
        const ThumbnailSize.square(200),
      );
      if (thumbData == null) return null;

      final thumbPath = p.join(_thumbsDir!.path, '${asset.id}.jpg');
      await File(thumbPath).writeAsBytes(thumbData);
      return thumbPath;
    } catch (_) {
      return null;
    }
  }

  // إجمالي حجم المجلد السري بالـ bytes
  Future<int> getTotalSize() async {
    if (_secureDir == null || !await _secureDir!.exists()) return 0;
    int total = 0;
    await for (final entity in _secureDir!.list(recursive: false)) {
      if (entity is File && !entity.path.endsWith('.nomedia')) {
        total += await entity.length();
      }
    }
    return total;
  }
}
