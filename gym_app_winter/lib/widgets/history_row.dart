import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/workout_history.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:intl/intl.dart';

/// One workout: its day, what was done, when and how long. A workout found by
/// an exercise shows the sets of that exercise instead.
class HistoryRow extends StatelessWidget {
  const HistoryRow({super.key, required this.hit, required this.onTap});

  final HistoryHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final workout = hit.workout;
    final quiet = AppText.secondary.copyWith(height: 18 / 14, color: p.secondary);
    final length = workout.length;
    final facts = [
      TimeOfDay.fromDateTime(workout.start).format(context),
      if (length != null) formatLength(length),
      workout.sets == 1 ? '1 set' : '${workout.sets} sets',
    ].join(' · ');
    return BouncingButton(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.row),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: AppText.scaled(32),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text('${workout.start.day}', style: AppText.section.copyWith(height: 24 / 20)),
                      Text(
                        DateFormat('EEE').format(workout.start),
                        style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: p.secondary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hit.exercises.isEmpty) ...[
                      Text(workout.title, style: AppText.row),
                      Text(facts, style: quiet),
                      if (workout.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('“${workout.description}”', maxLines: 3, overflow: TextOverflow.ellipsis, style: quiet),
                      ],
                    ] else
                      for (final (i, e) in hit.exercises.indexed) ...[
                        if (i > 0) const SizedBox(height: 4),
                        Text(e.name, style: AppText.row),
                        Text(formatSetsLine(e.logs, e.variant), style: quiet),
                      ],
                  ],
                ),
              ),
              if (workout.records > 0 && hit.exercises.isEmpty) ...[
                const SizedBox(width: 8),
                Semantics(
                  label: workout.records == 1 ? '1 record' : '${workout.records} records',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Icon(Icons.star_rounded, size: 16, color: p.gold),
                      const SizedBox(width: 4),
                      Text(
                        '${workout.records}',
                        style: AppText.secondary.copyWith(fontWeight: FontWeight.w700, color: p.gold),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.secondary),
            ],
          ),
        ),
      ),
    );
  }
}
