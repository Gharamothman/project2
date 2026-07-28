import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/ios_ui.dart';

// ═══════════════════════════════════════════════════════════════
// الأشخاص — واجهة فقط (التعرّف على الوجوه لسا ما تنفّذ).
// كل شخص = ألبوم خاص فيه، والاسم قابل للتعديل.
// ═══════════════════════════════════════════════════════════════

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final people = [
      for (var i = 1; i <= 8; i++) ('Person $i', (24 - i * 2).clamp(1, 99)),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: kIosGroupedBg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              IosLargeTitle(
                title: 'People',
                subtitle: '${people.length} people recognized',
                onBack: () => context.pop(),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: people.length,
                  itemBuilder: (_, i) {
                    final (name, count) = people[i];
                    return GestureDetector(
                      onTap: () =>
                          context.push(AppRoutes.personAlbum, extra: name),
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.navyDeep,
                                    AppColors.skyBlue
                                  ],
                                ),
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                              ),
                              child: const Icon(Icons.person_rounded,
                                  color: Colors.white, size: 38),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                          Text('$count photos',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ألبوم شخص واحد — صوره + إمكانية تسميته.
class PersonAlbumScreen extends StatefulWidget {
  final String name;
  const PersonAlbumScreen({super.key, required this.name});

  @override
  State<PersonAlbumScreen> createState() => _PersonAlbumScreenState();
}

class _PersonAlbumScreenState extends State<PersonAlbumScreen> {
  late String _name = widget.name;

  Future<void> _rename() async {
    final controller = TextEditingController(text: _name);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Person name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Ahmad'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null && value.isNotEmpty && mounted) {
      setState(() => _name = value);
    }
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
          child: Column(
            children: [
              IosLargeTitle(
                title: _name,
                subtitle: '12 photos',
                onBack: () => context.pop(),
                actions: [
                  GestureDetector(
                    onTap: _rename,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kIosSeparator),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_outlined,
                              size: 14, color: AppColors.navyDeep),
                          SizedBox(width: 4),
                          Text('Rename',
                              style: TextStyle(
                                  color: AppColors.navyDeep,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: 12,
                  itemBuilder: (_, i) => Container(
                    decoration: BoxDecoration(
                      color: AppColors.navyDeep.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kIosSeparator),
                    ),
                    child: const Icon(Icons.image_outlined,
                        color: AppColors.textHint, size: 26),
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
