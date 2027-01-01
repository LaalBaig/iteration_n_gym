import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/home_history_tile.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// The first tab: past training in one tile, the routines, and "Start workout"
/// fixed above the tab bar.
class WorkoutsTab extends StatefulWidget {
  const WorkoutsTab({super.key});

  @override
  State<WorkoutsTab> createState() => _WorkoutsTabState();
}

class _WorkoutsTabState extends State<WorkoutsTab> {
  final Stream<List<LogWithWorkoutAndExercise>> _logsStream =
      DatabaseService().db.watchAllLogsWithWorkoutAndExercise();
  final Stream<List<RoutineWithExercises>> _routinesStream = DatabaseService().db.watchAllRoutinesWithExercises();

  /// From the top of the tab bar to the start button, and the button itself.
  static const _startGap = 12.0;
  static const _startArea = _startGap + AppSize.mainButton;

  /// Gone from the list at once, before the database answers.
  final _deleted = <String>{};

  static String _exerciseSummary(Iterable<String> names) =>
      switch (names.length) {
        0 => 'No exercises',
        1 => '1 exercise · ${names.first}',
        final n => '$n exercises · ${names.join(', ')}',
      };

  void _startEmptyWorkout() {
    HapticFeedback.mediumImpact();
    // Active but not minimized: its page is open or was left some other way.
    if (!WorkoutManager().isActive) WorkoutManager().startWorkout();
    context.push('/active_workout');
  }

  void _startRoutine(RoutineWithExercises routine) {
    HapticFeedback.mediumImpact();
    WorkoutManager().startWorkout();
    int totalSetsCount = 0;
    for (final re in routine.exercises) {
      final ex = model.Exercise(
        id: '${DateTime.now().millisecondsSinceEpoch}_${re.exerciseName.hashCode}',
        name: re.exerciseName,
        category: re.category,
        lastLog: '',
        exerciseType: re.exerciseType,
        trackingType: re.trackingType,
      );
      WorkoutManager().addExercise(ex);

      if (re.sets != null && re.sets!.isNotEmpty) {
        try {
          final List<dynamic> parsedSets = jsonDecode(re.sets!);
          final isTimed = variantFor(
                trackingType: re.trackingType,
                exerciseType: re.exerciseType,
                category: re.category,
              ) ==
              LogSetCardVariant.timed;
          final List<Map<String, dynamic>> mappedSets = parsedSets.map<Map<String, dynamic>>((s) {
            if (isTimed) {
              // The routine's time is what to aim for, not time already done.
              // Older routines kept the seconds in `weight`.
              final target = ((s['time'] ?? s['weight'] ?? 0) as num).toInt();
              return {
                'weight': 0,
                'reps': 0,
                'time': 0,
                'isCompleted': 0,
                if (target > 0) 'targetTime': target,
              };
            }
            return {
              'weight': s['weight'] as num,
              'reps': (s['reps'] as num).toInt(),
              'isCompleted': 0,
              'isPrefilled': 1,
              'note': '',
            };
          }).toList();

          WorkoutManager().addLogsForExercise(re.exerciseName, mappedSets);
          totalSetsCount += mappedSets.length;
        } catch (e) {
          debugPrint("Error loading prefilled sets: $e");
        }
      }
    }
    if (totalSetsCount > 0) {
      WorkoutManager().updateSets(totalSetsCount);
    }
    context.push('/active_workout');
  }

  Future<void> _deleteRoutine(RoutineWithExercises routine) async {
    final db = DatabaseService().db;
    final id = routine.routine.id;
    setState(() => _deleted.add(id));
    await db.deleteRoutine(id);
    if (!mounted) return;
    showAppMessage(
      context,
      '${routine.routine.title} deleted',
      onUndo: () async {
        await db.restoreRoutine(routine);
        if (mounted) setState(() => _deleted.remove(id));
      },
      bottom: _startArea + AppSize.margin,
    );
  }

  void _showRoutineOptions(RoutineWithExercises routine) {
    showAppSheet<void>(
      context,
      title: routine.routine.title,
      text: _exerciseSummary(routine.exercises.map((e) => e.exerciseName)),
      children: (sheetContext) {
        void then(VoidCallback action) {
          Navigator.pop(sheetContext);
          action();
        }

        return [
          AppButton(
            label: 'Start workout',
            icon: Icons.play_arrow_rounded,
            kind: AppButtonKind.main,
            expand: true,
            height: 52,
            onTap: WorkoutManager().isActive ? null : () => then(() => _startRoutine(routine)),
          ),
          AppButton(
            label: 'Edit routine',
            icon: Icons.edit_outlined,
            expand: true,
            height: 52,
            onTap: () => then(() => context.push('/create_routine', extra: routine)),
          ),
          AppButton(
            label: 'Delete routine',
            icon: Icons.delete_outline_rounded,
            kind: AppButtonKind.plain,
            danger: true,
            expand: true,
            height: 52,
            onTap: () => then(() => _deleteRoutine(routine)),
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // The tab bar is part of this padding, because the page is drawn behind it.
    final barHeight = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        StreamBuilder<List<RoutineWithExercises>>(
          stream: _routinesStream,
          builder: (context, snapshot) => ListView(
            padding: EdgeInsets.fromLTRB(
              AppSize.margin,
              8,
              AppSize.margin,
              barHeight + _startArea + AppSize.section,
            ),
            children: [
              Semantics(header: true, child: Text('Workout', style: AppText.pageTitle)),
              const SizedBox(height: AppSize.margin),
              _buildHistoryTile(),
              const SizedBox(height: AppSize.section),
              // Nothing until the routines are known, so the empty state
              // doesn't flash by.
              if (snapshot.data case final routines?)
                ..._buildRoutines([
                  for (final r in routines)
                    if (!_deleted.contains(r.routine.id)) r,
                ]),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: barHeight,
          child: const BottomFade(height: _startArea + 12),
        ),
        Positioned(
          left: AppSize.margin,
          right: AppSize.margin,
          bottom: barHeight + _startGap,
          // The bar of a running workout takes this place (MinimizedWorkoutBar).
          child: ListenableBuilder(
            listenable: WorkoutManager(),
            builder: (context, _) => WorkoutManager().isActive && WorkoutManager().isMinimized
                ? const SizedBox.shrink()
                : AppButton(
                    label: 'Start workout',
                    icon: Icons.play_arrow_rounded,
                    kind: AppButtonKind.main,
                    expand: true,
                    height: AppSize.mainButton,
                    onTap: _startEmptyWorkout,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTile() => StreamBuilder<List<LogWithWorkoutAndExercise>>(
        stream: _logsStream,
        builder: (context, snapshot) {
          final logs = snapshot.data ?? const <LogWithWorkoutAndExercise>[];
          final now = DateTime.now();
          final setsByDay = <DateTime, int>{};
          for (final l in logs) {
            setsByDay.update(dayOf(l.workout.startTime), (n) => n + 1, ifAbsent: () => 1);
          }
          return HomeHistoryTile(
            setsByDay: setsByDay,
            workoutCount: {for (final l in logs) l.workout.id}.length,
            recordsThisMonth: recordsSince(logs, DateTime(now.year, now.month)),
            now: now,
            onTap: () => context.push('/workout_history'),
          );
        },
      );

  List<Widget> _buildRoutines(List<RoutineWithExercises> routines) => [
        Row(
          children: [
            Expanded(child: Semantics(header: true, child: Text('My Routines', style: AppText.section))),
            if (routines.isNotEmpty) ...[
              AppButton(
                label: 'Explore',
                kind: AppButtonKind.plain,
                semanticLabel: 'Explore ready-made routines',
                onTap: () => context.push('/explore_routines'),
              ),
              const SizedBox(width: 8),
            ],
            AppButton(
              label: 'Create',
              icon: Icons.add_rounded,
              kind: AppButtonKind.card,
              semanticLabel: 'Create routine',
              onTap: () => context.push('/create_routine'),
            ),
          ],
        ),
        if (routines.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'None yet. Add a ready-made one, or create your own.',
            style: AppText.secondary.copyWith(color: context.palette.secondary),
          ),
          const SizedBox(height: 12),
          AppListCard(
            children: [
              for (final routine in readyMadeRoutines.take(2)) _buildReadyMadeRow(routine),
              BouncingButton(
                onTap: () => context.push('/explore_routines'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.fromLTRB(AppSize.margin, 0, 12, 0),
                  child: Row(
                    children: [
                      Expanded(child: Text('See all ready-made routines', style: AppText.link)),
                      const Icon(Icons.chevron_right_rounded, size: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 8),
          // Rebuilt when a workout starts or ends, for the play buttons.
          ListenableBuilder(
            listenable: WorkoutManager(),
            builder: (context, _) => AppListCard(
              children: [for (final routine in routines) _buildRoutineRow(routine)],
            ),
          ),
        ],
      ];

  Widget _buildRoutineRow(RoutineWithExercises routine) {
    final p = context.palette;
    final title = routine.routine.title;
    return Dismissible(
      key: ValueKey('routine_${routine.routine.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: p.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline_rounded, color: p.page),
      ),
      onDismissed: (_) => _deleteRoutine(routine),
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(
          children: [
            Expanded(
              child: BouncingButton(
                semanticLabel: '$title, options',
                onTap: () => _showRoutineOptions(routine),
                child: Row(
                  children: [
                    Expanded(
                      child: _RoutineText(title, _exerciseSummary(routine.exercises.map((e) => e.exerciseName))),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.more_horiz_rounded, size: 24, color: p.secondary),
                    ),
                  ],
                ),
              ),
            ),
            AppIconButton(
              icon: Icons.play_arrow_rounded,
              semanticLabel: 'Start $title',
              fill: p.raised,
              onTap: WorkoutManager().isActive ? null : () => _startRoutine(routine),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyMadeRow(Map<String, dynamic> routine) {
    final title = routine['title'] as String;
    final exercises = routine['exercises'] as List<Map<String, dynamic>>;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(
        children: [
          Expanded(child: _RoutineText(title, _exerciseSummary(exercises.map((e) => e['name'] as String)))),
          const SizedBox(width: 8),
          AppButton(
            label: 'Add',
            semanticLabel: 'Add $title',
            onTap: () => DatabaseService().db.insertRoutine(title, exercises),
          ),
        ],
      ),
    );
  }
}

/// A routine's name in full, over one line of its exercises.
class _RoutineText extends StatelessWidget {
  const _RoutineText(this.title, this.exercises);

  final String title;
  final String exercises;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: AppSize.row),
        padding: const EdgeInsets.fromLTRB(AppSize.margin, 12, 0, 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.row),
            const SizedBox(height: 4),
            Text(
              exercises,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.secondary.copyWith(height: 18 / 14, color: context.palette.secondary),
            ),
          ],
        ),
      );
}
