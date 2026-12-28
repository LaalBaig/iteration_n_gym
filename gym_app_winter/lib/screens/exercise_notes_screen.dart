import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/exercise_note_tile.dart';

/// Every note left on one exercise, newest first.
class ExerciseNotesScreen extends StatefulWidget {
  const ExerciseNotesScreen({super.key, required this.exerciseName});

  final String exerciseName;

  @override
  State<ExerciseNotesScreen> createState() => _ExerciseNotesScreenState();
}

class _ExerciseNotesScreenState extends State<ExerciseNotesScreen> {
  late final Stream<List<ExerciseLogWithWorkout>> _stream =
      DatabaseService().db.watchLogsWithWorkoutForExercise(widget.exerciseName);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 72, // room for a name on two lines
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
        title: Column(
          children: [
            Text(
              "Notes",
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: ResponsiveHelper.sp(18),
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.exerciseName,
              textAlign: TextAlign.center,
              softWrap: true, // app bars turn wrapping off
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: ResponsiveHelper.sp(13)),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<ExerciseLogWithWorkout>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final notes = exerciseNotes(snapshot.data ?? const []);
          if (notes.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(ResponsiveHelper.w(24)),
                child: Text(
                  "No notes yet. Notes you add during a workout show up here.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: ResponsiveHelper.sp(15)),
                ),
              ),
            );
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(ResponsiveHelper.w(24), ResponsiveHelper.h(8), ResponsiveHelper.w(24), ResponsiveHelper.h(32)),
            children: [for (final note in notes) ExerciseNoteTile(note: note)],
          );
        },
      ),
    );
  }
}
