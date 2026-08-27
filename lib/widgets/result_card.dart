import 'package:flutter/material.dart';

import '../models/prediction.dart';
import '../utils/label_formatter.dart';

/// Displays a single [Prediction] as a card with crop/condition names,
/// a health status chip and a confidence bar.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.prediction,
    this.highlight = false,
  });

  final Prediction prediction;

  /// When `true` the card is styled as the primary (top) result.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool healthy = LabelFormatter.isHealthy(prediction.rawLabel);
    final bool background = LabelFormatter.isBackground(prediction.rawLabel);
    final Color accent = background
        ? Colors.blueGrey
        : healthy
            ? Colors.green
            : Colors.deepOrange;

    return Card(
      elevation: highlight ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: highlight
            ? BorderSide(color: accent.withValues(alpha: 0.6), width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    LabelFormatter.cropName(prediction.rawLabel),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _StatusChip(
                  label: background
                      ? 'Background'
                      : healthy
                          ? 'Healthy'
                          : 'Disease',
                  color: accent,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              LabelFormatter.conditionName(prediction.rawLabel),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: prediction.confidence.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: accent.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${prediction.confidencePercent.toStringAsFixed(1)}% confidence',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
