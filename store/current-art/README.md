# Current store artwork: realestateprep

App version: 1.3.0+5. Locales: English only.

The app and current listings are English-only. The phone instant-answer frame shows a real one-tap answer and its explanation. Tablet frame 04 shows the real exam results page with a sample run graded from the current bank, including answer review. Progress, exam history and daily goals are isolated demonstration data. Developer name, website and About/Settings rows are not shown. No upload to either store is implied. The Apple auxiliary files are separate from the iPhone and iPad screenshot slots.

| Platform | Files per locale | Pixel sizes |
|---|---:|---|
| Play phone | 8 | 1080 x 1920 |
| Play 7-inch tablet | 8 | 1200 x 1920 |
| Play 10-inch tablet | 8 | 1600 x 2560 |
| Play feature graphic | 1 | 1024 x 500 |
| Apple 6.9-inch iPhone | 10 | 1320 x 2868 |
| Apple 13-inch iPad | 10 | 2064 x 2752 |
| Apple auxiliary header and search artwork | 2 | 3840 x 1646; 3840 x 2560 |

The production Flutter widgets were rendered locally from this version. Phones, iPad and Android tablets were laid out independently; no tablet image was cut from a phone capture. Frames leave the rendered app pixels intact apart from proportionate resizing into the frame. JPEGs are RGB and under 8 MB; `manifest.json` has dimensions, byte sizes and SHA-256 hashes. To avoid using older files, take this set as a unit instead of mixing it with previous art or golden test fixtures.

## Reproduce locally

Use Flutter 3.50.3 and Pillow with libraqm and Noto fonts (the compositor takes `STORE_FONTS` for a custom font directory). The render used a disposable Flutter SDK. For `STORE_SHOTS=1` its Linux `flutter_tester` launcher drops the `--use-test-fonts` argument so missing platform fonts don't produce Ahem squares; this does not affect the app or regular tests. The widget harness loads the app's capture fonts locally. Tablet results use the Linux DejaVu Sans fallback for answer markers (override the font file with `STORE_SYMBOL_FONT`). After `flutter pub get` and the repo's localization generation if needed:

```sh
for target in phone ipad play7 play10; do
  STORE_SHOTS=1 STORE_LAYOUT="$target" flutter test --no-pub test/store_capture_test.dart
 done
python store/compose_store.py --app realestateprep
```

Source dimensions: [Apple App Store Connect](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/), [Google Play Console](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en).
