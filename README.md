# Crop Disease Detection

A Flutter app that detects crop diseases from leaf photos using an on-device
TensorFlow Lite model. Take a picture (or pick one from the gallery) and the
app classifies it into one of 39 PlantVillage classes, showing the crop, the
detected condition (disease or *healthy*) and a confidence score.

## How it works

| Stage | Detail |
|-------|--------|
| Input | Camera / gallery image via `image_picker` |
| Preprocess | Decode + resize to **200 x 200**, normalize RGB to `[0, 1]` (`image` package) |
| Model | `assets/model.tflite` — input `[1, 200, 200, 3]` float32, output `[1, 39]` float32 softmax |
| Inference | `tflite_flutter` (`Interpreter.fromAsset`) |
| Output | Top-3 predictions mapped to `assets/labels.txt`, formatted for the UI |

The model is a Keras CNN trained on the PlantVillage dataset. The 39th class is
`background` (used when no plant leaf is present).

## Project structure

```
lib/
  main.dart                     App entry point + theme
  models/prediction.dart        Prediction data class
  services/classifier.dart      TFLite model loading + preprocessing + inference
  utils/label_formatter.dart    Turns raw labels into crop / condition names
  widgets/result_card.dart      Confidence card UI
  screens/home_screen.dart      Main screen (pick image, run, show results)
assets/
  model.tflite                  The TFLite model
  labels.txt                    39 class labels (one per line)
```

## Running

```bash
flutter pub get
flutter run
```

Build a release APK:

```bash
flutter build apk --release
```

## Platform notes

- **Android:** `minSdk` is forced to 26 (required by `tflite_flutter`). Camera
  permission is declared in `AndroidManifest.xml`.
- **iOS:** `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` are
  set in `Info.plist`. Test on a physical device (TFLite may not work in the
  simulator).
- This project lives on `D:` while the pub cache is on `C:`, so
  `kotlin.incremental=false` is set in `android/gradle.properties` to avoid a
  Kotlin incremental-compilation cache crash across drive roots.

## Testing

```bash
flutter analyze
flutter test
```

## Disclaimer

Predictions run entirely on-device and are advisory only. Confirm important
agronomic decisions with a qualified expert.

