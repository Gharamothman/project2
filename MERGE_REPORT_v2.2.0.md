# PixMind merged baseline v2.2.0

## What this build is

This folder is a conservative merge with **project2-main as the base** (the teammates' newer frontend/application work) and the last relatively stable offline smart-search engine from **PixMind v2.1.1** added on top.

The merge deliberately avoids replacing the teammates' `lib/` tree wholesale. Their UI, editor, storage, albums and ObjectBox work stay in place; the previous AI/search engine is integrated as an additional local subsystem.

## Architecture after the merge

There are currently two local indexes on purpose:

1. **ObjectBox index (team version)** — used for the team's current analysis features such as dominant colors, duplicate detection and the newer album/UI architecture.
2. **SQLite AI search index (v2.1.1 engine)** — used for YOLO objects, English/Arabic OCR, scenes, people/faces, metadata/date fields, persistent indexing queue and compound smart search.

Keeping them side-by-side is the lowest-risk baseline. Unifying them can be a later cleanup after the merged app is proven stable on the phone.

## Teammate work preserved

No teammate files were removed. The merged project keeps their newer application/UI work, including the current gallery/navigation, editor flow, selection/favorites, secure-folder flow, album work, collage-related code, media details, ObjectBox entities/repositories, duplicate/color analysis and their newer search UI shell.

## Stable v2.1.1 functionality restored/integrated

- Persistent SQLite smart-search index and resumable queue.
- Newest-first manual indexing.
- **Index latest 20** quick test path.
- Full-library indexing.
- YOLO object detection using `assets/models/yolo11n_int8.tflite`.
- English OCR through ML Kit.
- Offline Arabic OCR through Tesseract (`ara.traineddata`).
- Scene labels through ML Kit image labeling.
- Color labels used by the v2.1.1 text parser; the team's visual color picker still uses ObjectBox.
- Metadata/date search.
- Compound typed queries with AND semantics on the same photo, for example:
  - `person:fouad object:car ocr:ahmad`
  - `person:"Fouad Dalloul" object:car ocr:"Ahmad Software"`
  - `color:red scene:beach date:2025`
- General text queries such as Arabic/English object/scene/color words.
- Face detection + MobileFaceNet embeddings + person grouping.
- Real People albums instead of the team's former `Person 1..8` placeholder list.
- 3-photo threshold for automatically shown person albums; named people may appear immediately.
- Face-crop album covers.
- Rename person, merge people, remove a wrong photo from a person, and face-only rebuild.
- Real OCR screen from photo details.
- Real **People in Photo** action from photo details.
- Background AI indexing toggle using WorkManager.
- Failed-queue retry.
- AI indexing statistics.

## Permission/device-health merge

- Photo access is the required permission for the gallery.
- Microphone remains optional; denying it does not block the gallery.
- Biometric support is preserved through `FlutterFragmentActivity`.
- The teammates' Android application ID/namespace is preserved: `com.example.untitled1`.
- The old thermal-status MethodChannel was merged into that same MainActivity.
- Battery below 20% blocks **background AI indexing only**. Manual foreground indexing remains allowed.
- Serious thermal state can pause both foreground/background AI indexing to protect the device.

## Search screen state

Working now:

- Text smart search via the v2.1.1 index.
- OCR-only search mode.
- General vs precise phrase mode.
- Team color-picker search via ObjectBox.
- Local index statistics, latest-20/full indexing, retry failed, Arabic OCR toggle, background indexing toggle.

Preserved as UI prototypes, not falsely presented as working AI:

- Image-to-image similarity search.
- Voice transcription/search.
- Video-audio semantic matching.

The current v2.1.1 AI index covers photos, not semantic video search.

## Models intentionally NOT added to this baseline

The separately supplied later experimental files (`edgeface_s_gamma_05.pt`, PaddleOCR detector/Arabic recognizer archives) are **not** wired into v2.2.0. The user identified v2.1.1 as the last relatively stable search baseline, so this merge stays on that proven model stack first. Those newer models can be evaluated after this merged baseline passes device testing.

## Files/areas most materially changed

- `lib/main.dart`
- `lib/core/router/app_router.dart`
- `lib/core/widgets/ios_ui.dart`
- `lib/features/search/search_screen.dart`
- `lib/features/albums/people_screen.dart`
- `lib/features/albums/smart_albums_screen.dart`
- `lib/features/detail/detail_screen.dart`
- `lib/features/permissions/permissions_screen.dart`
- `lib/data/database/db_helper.dart`
- `lib/data/prefs/app_prefs.dart`
- `lib/data/repositories/media_repository.dart`
- `lib/services/indexing_service.dart` (fixed a broken relative ObjectBox import in the team zip)
- `android/app/build.gradle.kts`
- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/kotlin/com/example/untitled1/MainActivity.kt`
- `pubspec.yaml`

New AI/search files are under `lib/services/ai`, `lib/services/gallery`, `lib/services/device`, `lib/features/search`, `lib/features/people`, `lib/features/ocr`, plus the corresponding models/repositories/assets.

## Validation performed in the merge environment

Completed:

- Both ZIPs were extracted and compared file-by-file.
- No teammate source files were deleted by the merge.
- Relative Dart import targets were checked after the merge; broken team ObjectBox import was fixed.
- `pubspec.yaml` parsed as valid YAML.
- `AndroidManifest.xml` parsed as valid XML.
- Basic delimiter/syntax-shape checks were performed across Dart files.
- Android package/path/namespace integration was reviewed after merging MainActivity functionality.

Not possible in this environment:

- `flutter pub get`
- `flutter analyze`
- `flutter test`
- compiling/installing an APK

There is no Flutter/Dart SDK in the sandbox used for this merge. Therefore v2.2.0 is a **code-integrated, statically inspected baseline**, not a claimed compiled APK. The first real gate is the build/test sequence in `BUILD_AND_TEST_v2.2.0.md`.
