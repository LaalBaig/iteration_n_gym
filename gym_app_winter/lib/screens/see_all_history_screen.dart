import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/utils/exercise_progress.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/entry_list_page.dart';
import 'package:gym_app_winter/widgets/entry_row.dart';

/// Every session of one exercise, newest first.
class SeeAllHistoryScreen extends StatefulWidget {
  const SeeAllHistoryScreen({super.key, required this.exerciseName});

  final String exerciseName;

  @override
  State<SeeAllHistoryScreen> createState() => _SeeAllHistoryScreenState();
}

class _SeeAllHistoryScreenState extends State<SeeAllHistoryScreen> {
  late final _logs = DatabaseService().db.watchLogsWithWorkoutForExercise(widget.exerciseName);
  Exercise? _exercise;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadExercise();
  }

  Future<void> _loadExercise() async {
    final db = DatabaseService().db;
    final rows = await (db.select(db.exercises)..where((t) => t.name.equals(widget.exerciseName))).get();
    if (!mounted) return;
    setState(() {
      _exercise = rows.where((e) => !e.isDeleted).firstOrNull ?? rows.firstOrNull;
      _isLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ExerciseLogWithWorkout>>(
        stream: _logs,
        builder: (context, snapshot) {
          final logs = _isLoaded ? snapshot.data : null;
          final exercise = _exercise;
          final variant = exercise == null
              ? variantFromLogs([for (final l in logs ?? const <ExerciseLogWithWorkout>[]) l.log])
              : variantFor(
                  trackingType: exercise.trackingType,
                  exerciseType: exercise.exerciseType,
                  category: exercise.category,
                );
          final sessions = logs == null ? null : exerciseSessions(logs, variant);
          final now = DateTime.now();
          return EntryListPage(
            title: 'Sessions',
            exerciseName: widget.exerciseName,
            count: sessions?.length,
            empty: 'No sessions yet.',
            itemBuilder: (context, i) => EntryRow.session(
              context: context,
              day: formatDay(sessions![i].date, now),
              sets: sessions[i].line,
              isRecord: sessions[i].recordIds.isNotEmpty,
              onTap: () => context.push('/workout/${Uri.encodeComponent(sessions[i].workout.id)}'),
            ),
          );
        },
      );
}
