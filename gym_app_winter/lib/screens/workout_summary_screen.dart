import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/main_screen.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/utils/workout_summary.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/pop_in.dart';
import 'package:gym_app_winter/widgets/week_card.dart';
import 'package:gym_app_winter/widgets/workout_parts.dart';
import 'package:intl/intl.dart';

/// The page after a workout is saved. It starts with the best thing the user
/// did: records, then the week, then what was better, then the workout.
class WorkoutSummaryScreen extends StatefulWidget {
  const WorkoutSummaryScreen({super.key, required this.workoutId});

  final String workoutId;

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  // A stream, because "View or edit" can change the workout.
  final Stream<List<LogWithWorkoutAndExercise>> _logs = DatabaseService().db.watchAllLogsWithWorkoutAndExercise();
  bool _left = false;

  void _done() {
    if (_left) return;
    _left = true;
    MainScreen.activeTabNotifier.value = 0;
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Behind this page is the workout page, now without a workout.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done();
      },
      child: StreamBuilder(
        stream: _logs,
        builder: (context, snapshot) {
          final logs = snapshot.data;
          final recap = logs == null ? null : WorkoutRecap.of(logs, widget.workoutId, DateTime.now(), goals: WeeklyGoal.goals.value);
          // Deleted through "View or edit".
          if (logs != null && recap == null) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _done() : null);
          return ActionPage(
            button: AppButton(
              label: 'Done',
              kind: AppButtonKind.main,
              expand: true,
              height: AppSize.mainButton,
              onTap: _done,
            ),
            children: recap == null ? const [] : _content(recap),
          );
        },
      ),
    );
  }

  List<Widget> _content(WorkoutRecap recap) {
    final p = context.palette;
    final records = recap.records.toList();
    final better = [for (final e in recap.exercises) if (e.better != null) e];
    final week = recap.week;
    return [
      const SizedBox(height: 24),
      if (records.isNotEmpty) ...[
        Align(
          alignment: Alignment.centerLeft,
          // The star's own margin, so its tip starts at the text's edge.
          child: Transform.translate(
            offset: const Offset(-5, 0),
            child: PopIn(child: Icon(Icons.star_rounded, size: 60, color: p.gold)),
          ),
        ),
        const SizedBox(height: 8),
      ],
      Semantics(header: true, child: Text(recap.title, style: AppText.pageTitle)),
      const SizedBox(height: 4),
      Text(
        DateFormat('EEEE, MMMM d').format(recap.start),
        style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
      ),
      if (records.isNotEmpty) ...[const SizedBox(height: 16), _Records(records)],
      if (week != null) ...[const SizedBox(height: 16), WeekCard(week)],
      if (better.isNotEmpty) ...[
        const SizedBox(height: 16),
        _ListedCard(
          header: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Semantics(header: true, child: Text('Better than last time', style: AppText.section)),
          ),
          rows: [for (final e in better) _ExerciseRow(name: e.name, text: e.better!)],
        ),
      ],
      const SizedBox(height: 16),
      _ListedCard(
        firstLine: true,
        header: _WorkoutTotals(recap, onEdit: () => context.push('/workout/${widget.workoutId}')),
        rows: [for (final e in recap.exercises) _ExerciseRow(name: e.name, text: e.sets, isRecord: e.record != null)],
      ),
    ];
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Container(height: 1, color: context.palette.raised);
}

class _Records extends StatelessWidget {
  const _Records(this.records);

  final List<SummaryExercise> records;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, e) in records.indexed) ...[
              if (i > 0) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: _Line()),
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: AppText.row),
                    const SizedBox(height: 4),
                    BigNumber(e.record!.value, e.record!.unit),
                    const SizedBox(height: 4),
                    Text(e.record!.text, style: AppText.link.copyWith(color: context.palette.gold)),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
}

/// A card with [rows] below its [header], and lines between them.
class _ListedCard extends StatelessWidget {
  const _ListedCard({required this.header, required this.rows, this.firstLine = false});

  final Widget header;
  final List<Widget> rows;
  final bool firstLine;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            for (final (i, row) in rows.indexed) ...[
              if (i > 0 || firstLine) const _Line(),
              row,
            ],
          ],
        ),
      );
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.name, required this.text, this.isRecord = false});

  final String name;
  final String text;
  final bool isRecord;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.row),
                Text(text, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
              ],
            ),
          ),
          if (isRecord) ...[
            const SizedBox(width: 8),
            Icon(Icons.star_rounded, size: 22, color: p.gold, semanticLabel: 'Record'),
          ],
        ],
      ),
    );
  }
}

class _WorkoutTotals extends StatelessWidget {
  const _WorkoutTotals(this.recap, {required this.onEdit});

  final WorkoutRecap recap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final totals = [
      (value: formatLength(recap.length), label: 'Duration'),
      (value: '${recap.sets}', label: recap.sets == 1 ? 'Set' : 'Sets'),
      if (recap.volumeKg > 0) (value: '${formatStatNumber(recap.volumeKg)} kg', label: 'Volume'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Semantics(header: true, child: Text('Workout', style: AppText.section))),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: Semantics(
                button: true,
                child: Container(
                  height: AppSize.touch,
                  alignment: Alignment.center,
                  child: Text('View or edit', style: AppText.link.copyWith(color: p.purple)),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: WorkoutTotals(totals: totals),
        ),
      ],
    );
  }
}
