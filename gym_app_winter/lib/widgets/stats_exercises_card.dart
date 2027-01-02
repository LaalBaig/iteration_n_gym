import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_segments.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/stats_muscles_card.dart' show StatBar;

/// The third Stats card: the exercises with the most volume, or the heaviest
/// sets. A row opens the exercise.
class StatsExercisesCard extends StatefulWidget {
  const StatsExercisesCard({super.key, required this.byVolume, required this.heaviest, required this.showRecords});

  final List<RankedExercise> byVolume;
  final List<HeaviestSet> heaviest;

  /// Off for all time, where every heaviest set is a record.
  final bool showRecords;

  @override
  State<StatsExercisesCard> createState() => _StatsExercisesCardState();
}

class _StatsExercisesCardState extends State<StatsExercisesCard> {
  var _heaviest = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final secondary = AppText.secondary.copyWith(color: p.secondary);
    final rows = _heaviest
        ? [
            for (final s in widget.heaviest)
              _Row(
                exercise: s.exercise,
                value: '${formatWeight(s.weightKg)} kg',
                detail: Row(
                  children: [
                    Expanded(
                      child: Text('${s.exercise.category} · ${s.reps} ${s.reps == 1 ? 'rep' : 'reps'}', style: secondary),
                    ),
                    if (s.isRecord && widget.showRecords) ...[
                      Icon(Icons.star_rounded, size: 16, color: p.gold),
                      const SizedBox(width: 4),
                      Text('Record', style: secondary.copyWith(fontWeight: FontWeight.w700, color: p.gold)),
                    ],
                  ],
                ),
              ),
          ]
        : [
            for (final e in widget.byVolume)
              _Row(
                exercise: e.exercise,
                value: '${formatStatNumber(e.volumeKg)} kg',
                detail: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 48),
                      child: Text(formatSets(e.sets.toDouble()), style: secondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: StatBar(part: e.volumeKg / widget.byVolume.first.volumeKg)),
                  ],
                ),
              ),
          ];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSize.margin, AppSize.margin, AppSize.margin, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Exercises', style: AppText.section)),
          const SizedBox(height: 12),
          AppSegments(
            semanticLabel: 'Exercise order',
            options: const {false: 'Most volume', true: 'Heaviest'},
            selected: _heaviest,
            onChanged: (v) => setState(() => _heaviest = v),
          ),
          const SizedBox(height: 4),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No weighted sets in this period', style: secondary),
            ),
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Container(height: 1, color: p.raised),
            row,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.exercise, required this.value, required this.detail});

  final Exercise exercise;
  final String value;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    // A permanently deleted exercise keeps its sets but has no page.
    final hasPage = exercise.id.isNotEmpty;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.row),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(exercise.name, style: AppText.row)),
                      const SizedBox(width: 12),
                      Text(value, style: AppText.button),
                    ],
                  ),
                  const SizedBox(height: 4),
                  detail,
                ],
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 20,
              child: hasPage
                  ? Icon(Icons.chevron_right_rounded, size: 20, color: context.palette.secondary)
                  : null,
            ),
          ],
        ),
      ),
    );
    return hasPage
        ? BouncingButton(
            onTap: () => context.push('/exercise_page/${Uri.encodeComponent(exercise.name)}'),
            child: content,
          )
        : content;
  }
}
