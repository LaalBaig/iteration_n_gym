import 'package:flutter/material.dart';
import 'package:figma_squircle/figma_squircle.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/constants/spacing.dart';
import 'package:gym_app_winter/widgets/insight_card.dart';

/// Headline numbers for the selected period.
class WorkoutSummaryCard extends StatelessWidget {
  final StatsSummary summary;
  final String periodLabel;

  const WorkoutSummaryCard({super.key, required this.summary, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final s = summary;

    return InsightCard(
      title: 'Summary',
      subtitle: periodLabel,
      icon: Icons.insights_rounded,
      trailing: IconButton(
        tooltip: 'What do these mean?',
        icon: const Icon(Icons.help_outline),
        onPressed: () => _showHelpDialog(context),
        color: colorScheme.onSurfaceVariant,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _StatItem(label: 'Workouts', value: '${s.workouts}')),
              Expanded(child: _StatItem(label: 'Sets', value: '${s.sets}')),
              Expanded(child: _StatItem(label: 'Reps', value: formatStatNumber(s.reps.toDouble()))),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: _StatItem(label: 'Volume', value: '${formatStatNumber(s.volumeKg)} kg', isHighlight: true)),
              Expanded(child: _StatItem(label: 'Heaviest', value: s.heaviestKg > 0 ? '${formatWeight(s.heaviestKg)} kg' : '–')),
              Expanded(child: _StatItem(label: 'Timed', value: s.timedSeconds > 0 ? formatSeconds(s.timedSeconds) : '–')),
            ],
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: SmoothRectangleBorder(
          borderRadius: SmoothBorderRadius(cornerRadius: 16, cornerSmoothing: 1.0),
        ),
        title: Text(
          'Summary',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _HelpRow(term: 'Workouts', explanation: 'Workouts with at least one logged set in this period.'),
            _HelpRow(term: 'Sets', explanation: 'All logged sets, including timed ones.'),
            _HelpRow(term: 'Reps', explanation: 'Reps across weighted and bodyweight sets.'),
            _HelpRow(
              term: 'Volume',
              explanation: 'Total weight moved (weight × reps per set, summed). '
                  'Bodyweight exercises use your bodyweight from Profile, so set it there to count them.',
            ),
            _HelpRow(term: 'Heaviest', explanation: 'The single heaviest weight logged.'),
            _HelpRow(term: 'Timed', explanation: 'Time spent on timed sets such as planks and cardio.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Got it',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  final String term;
  final String explanation;

  const _HelpRow({required this.term, required this.explanation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            term,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            explanation,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: ResponsiveHelper.sp(13),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlight;

  const _StatItem({
    required this.label,
    required this.value,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(12),
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(18),
              fontWeight: FontWeight.bold,
              color: isHighlight ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
