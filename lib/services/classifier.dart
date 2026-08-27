import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/prediction.dart';

/// Wraps the TensorFlow Lite crop-disease model and exposes a simple
/// [classifyImageFile] API.
///
/// The bundled model expects a `[1, 200, 200, 3]` float32 tensor with pixel
/// values normalized to the `[0, 1]` range, and produces a `[1, 39]` float32
/// softmax tensor whose indices line up with `assets/labels.txt`.
class Classifier {
  Classifier();

  static const String _modelAsset = 'assets/model.tflite';
  static const String _labelsAsset = 'assets/labels.txt';

  /// Model input side length (the model wants square 200x200 images).
  static const int inputSize = 200;

  Interpreter? _interpreter;
  List<String> _labels = <String>[];

  bool get isReady => _interpreter != null && _labels.isNotEmpty;

  /// Number of classes the loaded model can predict.
  int get numClasses => _labels.length;

  /// Loads the TFLite interpreter and the label list. Safe to call multiple
  /// times; subsequent calls are no-ops once initialized.
  Future<void> loadModel() async {
    if (isReady) return;

    final InterpreterOptions options = InterpreterOptions()..threads = 2;
    _interpreter = await Interpreter.fromAsset(_modelAsset, options: options);

    // Validate the model matches our expectations early so failures are loud.
    final Tensor inputTensor = _interpreter!.getInputTensor(0);
    final Tensor outputTensor = _interpreter!.getOutputTensor(0);
    final List<int> inShape = inputTensor.shape;
    final List<int> outShape = outputTensor.shape;

    _labels = await _loadLabels();

    assert(
      inShape.length == 4 &&
          inShape[1] == inputSize &&
          inShape[2] == inputSize &&
          inShape[3] == 3,
      'Unexpected input shape $inShape (expected [1, $inputSize, $inputSize, 3]).',
    );
    assert(
      outShape.length == 2 && outShape[1] == _labels.length,
      'Model output length ${outShape.last} does not match '
      '${_labels.length} labels.',
    );
  }

  Future<List<String>> _loadLabels() async {
    final String raw = await rootBundle.loadString(_labelsAsset);
    return raw
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList(growable: false);
  }

  /// Runs the model on [imageFile] and returns predictions sorted from the
  /// most to the least likely, limited to [topK] entries.
  Future<List<Prediction>> classifyImageFile(
    File imageFile, {
    int topK = 3,
  }) async {
    final Uint8List bytes = await imageFile.readAsBytes();
    return classifyImageBytes(bytes, topK: topK);
  }

  /// Runs the model on raw encoded image [bytes] (JPEG/PNG/...).
  Future<List<Prediction>> classifyImageBytes(
    Uint8List bytes, {
    int topK = 3,
  }) async {
    if (!isReady) {
      throw StateError('Classifier.loadModel() must complete before use.');
    }

    final img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Unable to decode the selected image.');
    }

    final List<List<List<List<double>>>> input = _preprocess(decoded);

    // Output buffer shaped [1, numClasses]; run() fills it in place.
    final List<List<double>> output = <List<double>>[
      List<double>.filled(numClasses, 0.0),
    ];

    _interpreter!.run(input, output);

    return _topK(output.first, topK);
  }

  /// Resizes to [inputSize] x [inputSize] and normalizes RGB to `[0, 1]`.
  List<List<List<List<double>>>> _preprocess(img.Image image) {
    final img.Image resized = img.copyResize(
      image,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    return <List<List<List<double>>>>[
      List<List<List<double>>>.generate(inputSize, (int y) {
        return List<List<double>>.generate(inputSize, (int x) {
          final img.Pixel pixel = resized.getPixel(x, y);
          return <double>[
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ];
        }, growable: false);
      }, growable: false),
    ];
  }

  List<Prediction> _topK(List<double> scores, int topK) {
    final List<Prediction> all = <Prediction>[
      for (int i = 0; i < scores.length; i++)
        Prediction(
          index: i,
          rawLabel: i < _labels.length ? _labels[i] : 'class_$i',
          confidence: scores[i],
        ),
    ]..sort((Prediction a, Prediction b) =>
        b.confidence.compareTo(a.confidence));

    final int count = topK.clamp(1, all.length);
    return all.sublist(0, count);
  }

  /// Releases native resources. Call from `dispose()`.
  void close() {
    _interpreter?.close();
    _interpreter = null;
  }
}
