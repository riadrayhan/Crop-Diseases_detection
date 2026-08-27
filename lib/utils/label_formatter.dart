import '../models/prediction.dart';

/// Helpers that turn the raw PlantVillage-style labels (e.g.
/// "tomato septoria leaf spot", "corn maize healthy", "background")
/// into human friendly crop / condition names for the UI.
class LabelFormatter {
  LabelFormatter._();

  /// Known crop keywords, ordered so multi-word crops resolve first.
  static const List<String> _crops = <String>[
    'pepper bell',
    'corn maize',
    'cherry including sour',
    'apple',
    'blueberry',
    'grape',
    'orange',
    'peach',
    'potato',
    'raspberry',
    'soybean',
    'squash',
    'strawberry',
    'tomato',
  ];

  /// Returns `true` when the label represents a healthy plant.
  static bool isHealthy(String rawLabel) =>
      rawLabel.toLowerCase().contains('healthy');

  /// Returns `true` for the non-plant "background" class.
  static bool isBackground(String rawLabel) =>
      rawLabel.trim().toLowerCase() == 'background';

  /// Extracts the crop / plant name from a raw label.
  ///
  /// "tomato septoria leaf spot" -> "Tomato"
  /// "corn maize common rust"    -> "Corn (maize)"
  static String cropName(String rawLabel) {
    if (isBackground(rawLabel)) return 'No plant detected';
    final String lower = rawLabel.trim().toLowerCase();
    for (final String crop in _crops) {
      if (lower == crop || lower.startsWith('$crop ')) {
        return _prettyCrop(crop);
      }
    }
    // Fallback: use the first word.
    final String first = lower.split(RegExp(r'\s+')).first;
    return _titleCase(first);
  }

  /// Extracts the disease / condition part of a raw label.
  ///
  /// "tomato septoria leaf spot" -> "Septoria Leaf Spot"
  /// "apple healthy"             -> "Healthy"
  static String conditionName(String rawLabel) {
    if (isBackground(rawLabel)) return 'Background';
    final String lower = rawLabel.trim().toLowerCase();
    for (final String crop in _crops) {
      if (lower == crop) return 'Healthy';
      if (lower.startsWith('$crop ')) {
        final String rest = lower.substring(crop.length).trim();
        return rest.isEmpty ? 'Healthy' : _titleCase(rest);
      }
    }
    return _titleCase(lower);
  }

  /// A compact one-line description, e.g. "Tomato · Septoria Leaf Spot".
  static String displayTitle(String rawLabel) {
    if (isBackground(rawLabel)) return 'No plant detected';
    return '${cropName(rawLabel)} \u00B7 ${conditionName(rawLabel)}';
  }

  /// Convenience overload working directly on a [Prediction].
  static String displayTitleOf(Prediction prediction) =>
      displayTitle(prediction.rawLabel);

  static String _prettyCrop(String crop) {
    switch (crop) {
      case 'corn maize':
        return 'Corn (maize)';
      case 'pepper bell':
        return 'Bell Pepper';
      case 'cherry including sour':
        return 'Cherry';
      default:
        return _titleCase(crop);
    }
  }

  static String _titleCase(String value) => value
      .split(RegExp(r'\s+'))
      .where((String w) => w.isNotEmpty)
      .map((String w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
