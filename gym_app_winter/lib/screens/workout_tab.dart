import 'dart:convert';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:flutter/material.dart';
import 'package:gym_app_winter/widgets/home_start_panel.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

// Workouts Tab Content
class WorkoutsTab extends StatefulWidget {
  const WorkoutsTab({super.key});

  @override
  State<WorkoutsTab> createState() => _WorkoutsTabState();
}

class _WorkoutsTabState extends State<WorkoutsTab> {
  final Stream<List<WorkoutWithLogs>> _historyStream = DatabaseService().db.watchWorkoutsWithLogs();
  final Stream<List<LogWithWorkoutAndExercise>> _logsStream =
      DatabaseService().db.watchAllLogsWithWorkoutAndExercise();
  final Stream<List<RoutineWithExercises>> _routinesStream = DatabaseService().db.watchAllRoutinesWithExercises();

  Widget _buildTitle(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Text(
        'Workout',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: 32,
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStartPanel() {
    return StreamBuilder<List<LogWithWorkoutAndExercise>>(
      stream: _logsStream,
      builder: (context, snapshot) {
        final logs = snapshot.data ?? const <LogWithWorkoutAndExercise>[];
        final now = DateTime.now();
        return HomeStartPanel(daysTrained: daysTrainedThisWeek(logs, now), todayIndex: now.weekday - 1);
      },
    );
  }

  /// A one-line outlined button, kept short so My Routines stays in view.
  Widget _buildRoutineAction(BuildContext context, {required FaIconData icon, required String label, required String route}) {
    final colorScheme = Theme.of(context).colorScheme;
    return BouncingButton(
      onTap: () => context.push(route),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(12), horizontal: ResponsiveHelper.w(12)),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(ResponsiveHelper.w(14)),
          border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FaIcon(icon, color: colorScheme.primary, size: ResponsiveHelper.w(15)),
            SizedBox(width: ResponsiveHelper.w(8)),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(14),
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  //   final TextEditingController _controller = TextEditingController();

  void _showRoutineOptions(BuildContext context, RoutineWithExercises routine) {
    final colorScheme = Theme.of(context).colorScheme;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(16.0)),
                child: Text(
                  routine.routine.title,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(18),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.play_arrow, color: colorScheme.primary),
                title: Text("Start Workout", style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _startWorkoutFromRoutine(context, routine);
                },
              ),
              ListTile(
                leading: Icon(Icons.edit_outlined, color: colorScheme.primary),
                title: Text("Edit Routine", style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/create_routine', extra: routine);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Colors.red),
                title: Text("Delete Routine", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      backgroundColor: Theme.of(dialogContext).colorScheme.surface,
                      title: Text("Delete Routine?"),
                      content: Text("Are you sure you want to delete '${routine.routine.title}'? This cannot be undone."),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: Text("Cancel", style: TextStyle(color: colorScheme.onSurfaceVariant)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: Text("Delete", style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await DatabaseService().db.deleteRoutine(routine.routine.id);
                  }
                },
              ),
              SizedBox(height: ResponsiveHelper.h(8)),
            ],
          ),
        );
      },
    );
  }

  void _startWorkoutFromRoutine(BuildContext context, RoutineWithExercises routine) {
    if (WorkoutManager().isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("A workout is already active. Complete or discard it first."),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final double bottomPadding = MediaQuery.of(context).padding.bottom;
    final double bottomInset = 72 + 16 + (bottomPadding > 0 ? bottomPadding * 0.6 : 8.0);

    // One scrolling view, so nothing above can squeeze My Routines on small
    // screens. Routines drive the tail: an empty or loading state fills the
    // rest of the screen and centres between the buttons and the nav bar.
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: StreamBuilder<List<RoutineWithExercises>>(
        stream: _routinesStream,
        builder: (context, snapshot) {
          final routines = snapshot.data ?? const <RoutineWithExercises>[];
          final loading = snapshot.connectionState == ConnectionState.waiting;

          return CustomScrollView(
            slivers: [
              SliverList.list(
                children: [
                  _buildTitle(context),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: _buildStartPanel(),
                  ),
                  _buildHistorySection(context),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 16, 24, 10),
                    child: Text(
                      "My Routines",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 20,
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildRoutineAction(
                            context,
                            icon: FontAwesomeIcons.plus,
                            label: "Create",
                            route: '/create_routine',
                          ),
                        ),
                        SizedBox(width: ResponsiveHelper.w(12)),
                        Expanded(
                          child: _buildRoutineAction(
                            context,
                            icon: FontAwesomeIcons.magnifyingGlass,
                            label: "Explore",
                            route: '/explore_routines',
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(12)),
                ],
              ),
              if (loading || routines.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, bottomInset),
                    child: Center(
                      child: loading
                          ? const CircularProgressIndicator()
                          : Text(
                              "No routines yet. Create one above!",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: ResponsiveHelper.sp(16),
                              ),
                            ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, bottomInset),
                  sliver: SliverList.list(
                    children: [
                      for (final item in routines) _buildRoutineRow(context, item, colorScheme),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRoutineRow(BuildContext context, RoutineWithExercises item, ColorScheme colorScheme) {
    final exercisesString = item.exercises.map((e) => e.exerciseName).join(", ");
    return Padding(
      padding: EdgeInsets.only(bottom: 12.0),
      child: Dismissible(
        key: Key('routine_${item.routine.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: EdgeInsets.only(right: 20.0),
          decoration: BoxDecoration(
            color: Colors.redAccent.shade200,
            borderRadius: BorderRadius.circular(ResponsiveHelper.w(16)),
          ),
          child: Icon(
            Icons.delete,
            color: Colors.white,
          ),
        ),
        confirmDismiss: (direction) async {
          return await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: Theme.of(dialogContext).colorScheme.surface,
              title: Text("Delete Routine?"),
              content: Text("Are you sure you want to delete '${item.routine.title}'? This cannot be undone."),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text("Cancel", style: TextStyle(color: colorScheme.onSurfaceVariant)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text("Delete", style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          );
        },
        onDismissed: (direction) async {
          await DatabaseService().db.deleteRoutine(item.routine.id);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Routine '${item.routine.title}' deleted"),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: _buildRoutineTile(
          context,
          routine: item,
          title: item.routine.title,
          subtitle: exercisesString.isNotEmpty ? exercisesString : "No exercises added",
          exerciseCount: item.exercises.length,
        ),
      ),
    );
  }

  /// "History" header + the most recent workout as a one-line tile.
  Widget _buildHistorySection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "History",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 20,
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push('/workout_history'),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(4)),
                  child: Text(
                    "See all ›",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(15),
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveHelper.h(10)),
          StreamBuilder<List<WorkoutWithLogs>>(
            stream: _historyStream,
            builder: (context, snapshot) {
              final latest = (snapshot.data ?? const <WorkoutWithLogs>[]).firstOrNull;
              final String title;
              final String subtitle;
              if (latest == null) {
                title = "No workouts yet";
                subtitle = "Finished workouts show up here";
              } else {
                final names = latest.exerciseNames;
                final sets = latest.logs.length;
                title = "Last: ${DateFormat('EEEE, MMM d').format(latest.workout.startTime)}";
                subtitle = [
                  if (names.isNotEmpty)
                    names.length <= 2 ? names.join(', ') : '${names.first} +${names.length - 1} more',
                  sets == 1 ? '1 set' : '$sets sets',
                ].join(' • ');
              }
              return BouncingButton(
                onTap: () => latest == null
                    ? context.push('/workout_history')
                    : context.push('/workout/${Uri.encodeComponent(latest.workout.id)}'),
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(12), horizontal: ResponsiveHelper.w(12)),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(ResponsiveHelper.w(16)),
                    border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                        ),
                        child: Icon(Icons.history, color: colorScheme.primary, size: ResponsiveHelper.w(22)),
                      ),
                      SizedBox(width: ResponsiveHelper.w(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: ResponsiveHelper.sp(15),
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: ResponsiveHelper.h(2)),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: ResponsiveHelper.sp(13),
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant, size: ResponsiveHelper.w(22)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRoutineTile(
    BuildContext context, {
    required RoutineWithExercises routine,
    required String title,
    required String subtitle,
    required int exerciseCount,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return BouncingButton(
      onTap: () {
        _showRoutineOptions(context, routine);
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16), vertical: ResponsiveHelper.h(12)),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(ResponsiveHelper.w(16)),
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            // Icon Badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
              ),
              child: Center(
                child: Icon(
                  Icons.assignment_outlined,
                  color: colorScheme.primary,
                  size: ResponsiveHelper.w(20),
                ),
              ),
            ),
            SizedBox(width: ResponsiveHelper.w(12)),
            // Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(16),
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(4)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(12),
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: ResponsiveHelper.w(12)),
            // Play Button
            GestureDetector(
              onTap: () {
                _startWorkoutFromRoutine(context, routine);
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.play_arrow,
                    color: colorScheme.primary,
                    size: ResponsiveHelper.w(20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
