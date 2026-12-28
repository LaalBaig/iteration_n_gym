import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/widgets/exercise_note_tile.dart';
import 'package:gym_app_winter/widgets/history_tile.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/progress_chart.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:gym_app_winter/widgets/rest_timer_button.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/workout_manager.dart';

class ExercisePage extends StatefulWidget {
  const ExercisePage({super.key, required this.exerciseName});
  final String exerciseName;

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  Exercise? _exercise;

  /// The route's name, until the exercise is renamed from this page.
  late String _name = widget.exerciseName;

  /// Bumped to start the set card afresh after a change of type.
  int _cardVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadExercise();
  }

  Future<void> _loadExercise() async {
    final db = DatabaseService().db;
    final list = await (db.select(db.exercises)..where((t) => t.name.equals(_name))).get();
    if (list.isNotEmpty && mounted) {
      setState(() {
        _exercise = list.firstWhere((e) => !e.isDeleted, orElse: () => list.first);
      });
    }
  }

  Future<void> _editExercise() async {
    FocusScope.of(context).unfocus();
    final saved = await context.push<CatalogExercise>('/custom', extra: _exercise);
    if (saved == null || !mounted) return;
    LogSetCardVariant variant(String category, String? tracking, String? type) =>
        variantFor(category: category, trackingType: tracking, exerciseType: type);
    final old = _exercise!;
    final typeChanged = variant(old.category, old.trackingType, old.exerciseType) !=
        variant(saved.category, saved.trackingType, saved.exerciseType);
    // Half-entered sets on this page would be read as the new type.
    if (typeChanged) WorkoutManager().removeExercise(saved.name);
    setState(() => _name = saved.name);
    await _loadExercise();
    if (typeChanged && mounted) setState(() => _cardVersion++);
  }

  void onChanged(String e) {
    print("hello world");
  }

  // Removed local session array: final List<HistoryTile> history = [];

  @override
  Widget build(BuildContext context) {
    LogSetCardVariant variant = LogSetCardVariant.weighted;
    if (_exercise != null) {
      final tType = _exercise!.trackingType?.toLowerCase();
      final eType = _exercise!.exerciseType?.toLowerCase();
      final cat = _exercise!.category.toLowerCase();

      if (tType == 'time based' || tType == 'timed' || cat == 'timed' || cat == 'cardio') {
        variant = LogSetCardVariant.timed;
      } else if (eType == 'bodyweight' || cat == 'bodyweight') {
        variant = LogSetCardVariant.bodyweight;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: GestureDetector(
        onTap: () {
          // Dismiss keyboard when tapping outside
          FocusScope.of(context).unfocus();
        },
        child: SafeArea(
          minimum: EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: StreamBuilder<List<ExerciseLogWithWorkout>>(
            stream: DatabaseService().db.watchLogsWithWorkoutForExercise(_name),
            builder: (context, snapshot) {
              final logs = snapshot.data ?? [];
              
              final prIds = prLogIds(logs, variant);

              // Group logs by workoutId
              final Map<String, List<ExerciseLogWithWorkout>> groupedLogs = {};
              for (var log in logs) {
                groupedLogs.putIfAbsent(log.log.workoutId, () => []).add(log);
              }

              // Create HistoryTiles from grouped logs
              final List<HistoryTile> history = groupedLogs.entries.map((entry) {
                final workout = entry.value.first.workout;
                final set1 = entry.value.firstWhere(
                  (e) => e.log.setNumber == 1,
                  orElse: () => entry.value.first,
                );
                return HistoryTile(
                  setData: entry.value.map((e) => {
                    'weight': e.log.weight,
                    'reps': e.log.reps,
                    'time': e.log.time ?? e.log.weight.toInt(),
                    'isPR': prIds.contains(e.log.id) ? 1 : 0,
                  }).toList(),
                  variant: loggedVariant(set1.log, variant),
                  workoutId: entry.key,
                  date: workout.startTime,
                  bodyweightKg: workout.bodyweightKg,
                  isWorkout: !workout.isStandalone,
                  note: set1.log.notes,
                );
              }).toList();
              final notes = exerciseNotes(logs);

              return ListView(
                padding: EdgeInsets.only(bottom: ResponsiveHelper.h(32)),
                children: [
                  Row(
                    children: [
                      BouncingButton(
                        onTap: () {
                          context.pop();
                          FocusScope.of(context).unfocus();
                        },
                        child: Icon(Icons.arrow_back),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(12, 6, 0, 6),
                          child: Builder(
                            builder: (context) {
                              final titleLen = _name.length;
                              final hasLongWord = _name.split(' ').any((word) => word.length > 13);
                              
                              double fontSize = 24;
                              if (titleLen > 24) {
                                fontSize = 16;
                              } else if (titleLen > 18 || hasLongWord) {
                                fontSize = 18;
                              } else if (titleLen > 12) {
                                fontSize = 22;
                              }

                              return Text(
                                _name,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: fontSize,
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      if (_exercise != null && isCustomExerciseId(_exercise!.id))
                        IconButton(
                          tooltip: "Edit exercise",
                          icon: Icon(Icons.edit_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          onPressed: _editExercise,
                        ),
                      const RestTimerButton(),
                    ],
                  ),
                  SizedBox(height: ResponsiveHelper.h(24)),
                  LogSetCard(
                    key: ValueKey(_cardVersion),
                    exerciseName: _name,
                    variant: variant,
                    onFinish: (setData) async {
                      // Create a new workout for this log (standalone log)
                      final workoutId = DateTime.now().millisecondsSinceEpoch.toString();
                      await DatabaseService().db.insertWorkout(
                        WorkoutsCompanion.insert(
                          id: workoutId,
                          startTime: DateTime.now(),
                          endTime: Value(DateTime.now()),
                          isStandalone: const Value(true),
                          bodyweightKg: Value(Bodyweight.kg.value),
                        ),
                      );

                      // Insert each set
                      for (int i = 0; i < setData.length; i++) {
                        await DatabaseService().db.insertExerciseLog(
                          ExerciseLogsCompanion.insert(
                            workoutId: workoutId,
                            exerciseId: Value(_exercise?.id),
                            exerciseName: _name,
                            setNumber: i + 1,
                            weight: setWeight(setData[i]),
                            reps: (setData[i]['reps'] as int?) ?? 0,
                            time: setData[i].containsKey('time') ? Value(setData[i]['time'] as int?) : const Value.absent(),
                          ),
                        );
                      }
                      
                      await DatabaseService().db.refreshLastLogs();
                    },
                    onAddSet: () {},
                  ),
                  SizedBox(height: ResponsiveHelper.h(24)),
                  ProgressChart(
                    // One chart, one unit: sets of the current type only.
                    history: history.where((t) => t.variant == variant).toList(),
                    variant: variant,
                    initialMetric: variant == LogSetCardVariant.timed
                        ? 'Time'
                        : variant == LogSetCardVariant.bodyweight
                            ? 'Reps'
                            : 'Volume',
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: ResponsiveHelper.h(24)),
                      Row(
                        children: [
                          Text(
                            "History",
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 24,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          BouncingButton(
                            onTap: () {
                              context.push(
                                '/see_all_history/${Uri.encodeComponent(_name)}',
                                extra: history
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(12, 6, 0, 0),
                              child: Text(
                                "See All",
                                style: TextStyle(
                                  fontSize: ResponsiveHelper.sp(16),
                                  fontWeight: FontWeight.w400,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: ResponsiveHelper.h(12)),
                      SizedBox(
                        height: history.any((t) => t.note != null && t.note!.isNotEmpty) ? 320 : 280,
                        child: history.isEmpty
                          ? Center(child: Text("No history yet", style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)))
                          : ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: history.length,
                              itemBuilder: (context, index) {
                                return Container(
                                  width: 300,
                                  padding: EdgeInsets.only(right: 16),
                                  child: history[index],
                                );
                              },
                            ),
                      ),
                    ],
                  ),
                  _buildNotesSection(context, notes),
                ],
              );
            }
          ),
        ),
      ),
    );
  }

  /// The three latest notes, with "See All" once there are more.
  Widget _buildNotesSection(BuildContext context, List<ExerciseNote> notes) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: ResponsiveHelper.h(24)),
        Row(
          children: [
            Text(
              "Notes",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 24,
                color: colorScheme.onSurface,
              ),
            ),
            if (notes.length > 3)
              BouncingButton(
                onTap: () => context.push('/exercise_notes/${Uri.encodeComponent(_name)}'),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 6, 0, 0),
                  child: Text(
                    "See All (${notes.length})",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(16),
                      fontWeight: FontWeight.w400,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: ResponsiveHelper.h(12)),
        if (notes.isEmpty)
          Text(
            "Notes you add during a workout show up here.",
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: ResponsiveHelper.sp(14)),
          )
        else
          for (final note in notes.take(3)) ExerciseNoteTile(note: note),
      ],
    );
  }
}
