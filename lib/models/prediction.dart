/// A single classification result produced by the [Classifier].
///
/// [rawLabel] is the untouched line from `labels.txt` (e.g.
/// "tomato septoria leaf spot"), while [confidence] is the softmax
/// probability in the range 0.0 - 1.0.
class Prediction {
  const Prediction({
    required this.index,
    required this.rawLabel,
    required this.confidence,
  });

  /// Index of the class inside the model output tensor / labels file.
  final int index;

  /// The raw label text exactly as stored in `labels.txt`.
  final String rawLabel;

  /// Softmax probability for this class, between 0.0 and 1.0.
  final double confidence;

  /// Confidence expressed as a 0 - 100 percentage.
  double get confidencePercent => confidence * 100.0;

  @override
  String toString() =>
      'Prediction(index: $index, rawLabel: $rawLabel, '
      'confidence: ${confidencePercent.toStringAsFixed(2)}%)';
}
