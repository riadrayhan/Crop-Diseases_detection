import 'package:crop_disease_detection/models/prediction.dart';
import 'package:crop_disease_detection/utils/label_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LabelFormatter', () {
    test('splits a disease label into crop and condition', () {
      const String raw = 'tomato septoria leaf spot';
      expect(LabelFormatter.cropName(raw), 'Tomato');
      expect(LabelFormatter.conditionName(raw), 'Septoria Leaf Spot');
      expect(LabelFormatter.isHealthy(raw), isFalse);
      expect(LabelFormatter.isBackground(raw), isFalse);
    });

    test('handles healthy labels', () {
      const String raw = 'apple healthy';
      expect(LabelFormatter.cropName(raw), 'Apple');
      expect(LabelFormatter.conditionName(raw), 'Healthy');
      expect(LabelFormatter.isHealthy(raw), isTrue);
    });

    test('prettifies multi-word crops', () {
      expect(LabelFormatter.cropName('corn maize common rust'),
          'Corn (maize)');
      expect(LabelFormatter.conditionName('corn maize common rust'),
          'Common Rust');
      expect(LabelFormatter.cropName('pepper bell healthy'), 'Bell Pepper');
    });

    test('detects the background class', () {
      expect(LabelFormatter.isBackground('background'), isTrue);
      expect(LabelFormatter.cropName('background'), 'No plant detected');
    });
  });

  group('Prediction', () {
    test('confidencePercent scales the probability', () {
      const Prediction p = Prediction(
        index: 0,
        rawLabel: 'apple healthy',
        confidence: 0.4237,
      );
      expect(p.confidencePercent, closeTo(42.37, 1e-6));
    });
  });
}
