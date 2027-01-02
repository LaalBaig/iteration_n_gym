import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/entry_list_page.dart';
import 'package:gym_app_winter/widgets/entry_row.dart';

/// Every note left on one exercise, newest first.
class ExerciseNotesScreen extends StatefulWidget {
  const ExerciseNotesScreen({super.key, required this.exerciseName});

  final String exerciseName;

  @override
  State<ExerciseNotesScreen> createState() => _ExerciseNotesScreenState();
}

class _ExerciseNotesScreenState extends State<ExerciseNotesScreen> {
  late final _logs = DatabaseService().db.watchLogsWithWorkoutForExercise(widget.exerciseName);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ExerciseLogWithWorkout>>(
        stream: _logs,
        builder: (context, snapshot) {
          final notes = snapshot.hasData ? exerciseNotes(snapshot.data!) : null;
          final now = DateTime.now();
          return EntryListPage(
            title: 'Notes',
            exerciseName: widget.exerciseName,
            count: notes?.length,
            empty: 'No notes yet. Notes you add during a workout show up here.',
            itemBuilder: (context, i) => EntryRow.note(
              context: context,
              day: formatDay(notes![i].date, now),
              note: notes[i].text,
              onTap: () => context.push('/workout/${Uri.encodeComponent(notes[i].workoutId)}'),
            ),
          );
        },
      );
}
