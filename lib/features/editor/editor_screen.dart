import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';

// ⚠️ المحرّر مؤقتاً "قريباً": حزمة pro_image_editor الحالية غير متوافقة مع
// نسخة Flutter المثبّتة (3.41.9). لإعادة التفعيل: ثبّت نسخة pro_image_editor
// متوافقة، ورجّع تكامل ProImageEditor.file مع onImageEditingComplete.
class EditingScreen extends StatelessWidget {
  final String assetId;
  const EditingScreen({super.key, required this.assetId});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AppColors.lightBackground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: Material(
                        color: Colors.white,
                        elevation: 1.5,
                        shadowColor: AppColors.navyDeep.withOpacity(0.2),
                        shape: CircleBorder(
                            side: BorderSide(
                                color: AppColors.navyDeep.withOpacity(0.06))),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => context.pop(),
                          child: const Center(
                              child: Icon(Icons.arrow_back_rounded,
                                  color: AppColors.navyDeep, size: 20)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Edit',
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5)),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.navyDeep.withOpacity(0.06),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.tune_rounded,
                            color: AppColors.navyDeep.withOpacity(0.55),
                            size: 44),
                      ),
                      const SizedBox(height: 20),
                      const Text('Editor coming soon',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
