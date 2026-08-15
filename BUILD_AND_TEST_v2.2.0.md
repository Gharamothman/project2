# Build and first-device test — PixMind merged v2.2.0

## 1. First build from the merged folder

From Git Bash / terminal in the project root:

```bash
chmod +x install_mobilefacenet_android_libs.sh tool/*.sh
./install_mobilefacenet_android_libs.sh
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The included `pubspec.lock` comes from the teammate base. The first `flutter pub get` is expected to update it and add the restored AI dependencies; keep the newly generated lock after the first successful build.

The native-runtime install script needs internet once to download the LiteRT AAR that supplies `libtensorflowlite_jni.so` for MobileFaceNet.

If `flutter analyze` reports warnings only, inspect them; if it reports compile errors, fix those before installing the APK.

After the debug APK builds successfully, use the normal release build:

```bash
./tool/build_release_apk.sh
```

Expected arm64 output:

```text
dist/PixMind-merged-v2.2.0-arm64-v8a.apk
```

## 2. First smoke test on the phone

Do **not** start with the full library. First prove the merged path on the latest 20 photos.

1. Open the app and allow photo access. Microphone can be denied; the gallery should still open.
2. Confirm the teammates' newer gallery/UI/editor still opens normally.
3. Open **Search**.
4. Press **Index latest 20**.
5. Watch the AI statistics and confirm Indexed increases; note Failed, Faces and Arabic OCR counts.
6. Search for an obvious object in those 20 photos, e.g. `person`, `car`, `cat`, `laptop` depending on the actual photos.
7. Switch to OCR search and query a clearly visible English word from a screenshot/photo.
8. If one of the 20 contains Arabic text, keep Arabic OCR enabled and test a distinctive Arabic word.
9. Try a compound query when the same image contains the conditions, e.g. `object:car ocr:toyota`.
10. Open a photo detail page -> options -> **Extract Text (OCR)** and verify the OCR screen really runs.
11. Open a photo containing a clear face -> options -> **People in Photo**.
12. Open **People** and verify it is real detected-person data, not `Person 1..8` placeholders.
13. Test a teammate feature such as editing/cropping a photo, favorites, selection, or secure folder to verify the base UI was not regressed.

## 3. Only after latest-20 passes

Run **Index all** from Search. The queue is persistent/resumable, so stopping the run should not require rebuilding the already completed stages.

For background indexing, enable the toggle only after foreground indexing is proven stable. Below 20% battery, background work should pause; manual indexing should still be available.

## 4. What to capture if something fails

For a build failure, copy the terminal output beginning roughly 30-50 lines before the first `FAILURE`, `Error`, or `Exception`.

For a runtime failure, report:

- phone model + Android version;
- what button/action was used;
- Search AI statistics at that moment;
- whether latest-20 or full indexing was running;
- exact visible error text or a screenshot;
- for wrong search results, one example query and what is visibly present in the expected photo.

That will let the next fix target the merged baseline instead of guessing between the two old projects.
