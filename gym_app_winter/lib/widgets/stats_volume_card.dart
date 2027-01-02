import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';

/// The first Stats card: how much was lifted, against the time before, with a
/// bar for each part of the period and the other totals.
class StatsVolumeCard extends StatefulWidget {
  const StatsVolumeCard({
    super.key,
    required this.range,
    required this.summary,
    required this.comparison,
    required this.buckets,
    required this.values,
  });

  final String range;
  final StatsSummary summary;
  final ({String text, bool more})? comparison;
  final PeriodBuckets buckets;

  /// Volume for each of [buckets].
  final List<double> values;

  @override
  State<StatsVolumeCard> createState() => _StatsVolumeCardState();
}

class _StatsVolumeCardState extends State<StatsVolumeCard> {
  /// The tapped bar; until then the highest one is described.
  int? _picked;

  static const _terms = {
    'Volume': 'Weight × reps, added for all sets. Bodyweight exercises use the bodyweight in your Profile.',
    'Sets': 'All logged sets, timed sets too.',
    'Reps': 'Reps in weighted and bodyweight sets.',
    'Timed': 'Time in timed sets, such as planks and cardio.',
    'Muscles': 'A set counts 1 for the main muscle and 0.5 for each other muscle.',
    'Balance': 'A set counts once for each body region.',
    'Record': 'A set that no earlier set matched or beat.',
  };

  void _explain() {
    final secondary = context.palette.secondary;
    showAppSheet<void>(
      context,
      title: 'What these numbers mean',
      children: (sheetContext) => [
        for (final MapEntry(key: term, value: meaning) in _terms.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(term, style: AppText.link),
                Text(meaning, style: AppText.secondary.copyWith(color: secondary)),
              ],
            ),
          ),
        AppButton(label: 'Done', expand: true, height: 52, onTap: () => Navigator.pop(sheetContext)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = widget.summary;
    final most = widget.values.reduce(math.max);
    final picked = _picked ?? widget.values.indexOf(most);
    String barText(int i) => '${widget.buckets.names[i]}: ${formatStatNumber(widget.values[i])} kg';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Volume · ${widget.range}',
                  style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
                ),
              ),
              // Touch area of 44 that does not push the row apart.
              SizedBox(
                width: 33,
                height: 24,
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: AppSize.touch,
                  maxHeight: AppSize.touch,
                  child: AppIconButton(
                    icon: Icons.help_outline_rounded,
                    semanticLabel: 'What do these numbers mean?',
                    color: p.secondary,
                    onTap: _explain,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(formatStatNumber(s.volumeKg), style: AppText.largeNumber),
                const SizedBox(width: 4),
                Text('kg', style: AppText.section.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (widget.comparison case final comparison?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                comparison.text,
                style: AppText.link.copyWith(color: comparison.more ? p.purple : p.secondary),
              ),
            ),
          // Only timed sets, or no bodyweight yet: no row of empty bars.
          if (most > 0) ...[
            const SizedBox(height: 20),
            Semantics(
              liveRegion: true,
              child: Text(barText(picked), style: AppText.secondary.copyWith(color: p.secondary)),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, value) in widget.values.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == picked,
                      label: barText(i),
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _picked = i);
                        },
                        child: _Bar(
                          label: widget.buckets.labels[i],
                          part: value / most,
                          picked: i == picked,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSize.section),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (label, value)) in [
                ('Workouts', '${s.workouts}'),
                ('Sets', formatStatNumber(s.sets.toDouble())),
                ('Reps', formatStatNumber(s.reps.toDouble())),
                if (s.timedSeconds > 0) ('Timed', formatSeconds(s.timedSeconds)),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _Total(label: label, value: value)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.part, required this.picked});

  static const _height = 88.0;

  final String label;

  /// 0 to 1 of the highest bar.
  final double part;
  final bool picked;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        SizedBox(
          height: _height,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              widthFactor: 0.62,
              child: Center(
                heightFactor: 1,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 28),
                  height: part > 0 ? math.max(3, _height * part) : 3,
                  decoration: BoxDecoration(
                    color: part <= 0
                        ? p.line
                        : picked
                            ? p.purple
                            : p.heat[2],
                    borderRadius:
                        part > 0 ? const BorderRadius.vertical(top: Radius.circular(4)) : BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: AppText.label.copyWith(
              fontWeight: picked ? FontWeight.w700 : FontWeight.w500,
              color: picked ? p.text : p.secondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: AppText.label.copyWith(color: context.palette.secondary)),
            ),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.section)),
          ],
        ),
      );
}
