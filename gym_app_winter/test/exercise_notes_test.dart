import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/exercise_notes_screen.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  // See workout_detail_screen_test.dart for why DB work runs under runAsync.
  Future<void> seed({bool withNotes = true}) async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
    DatabaseService().db = db;
    await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench Press', category: 'Chest', lastLog: ''));
    if (!withNotes) return;
    for (final (id, start, note) in [
      ('w1', DateTime(2026, 11, 1), 'Shoulder twinge'),
      ('w2', DateTime(2026, 11, 4), 'Paused reps, wide grip'),
    ]) {
      await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: start));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: id, exerciseId: const Value('bench'), exerciseName: 'Bench Press', setNumber: 1, weight: 60, reps: 5,
        notes: Value(note),
      ));
    }
  }

  Future<void> pump(WidgetTester tester, Widget home, {ThemeData? theme, bool withNotes = true}) async {
    await tester.runAsync(() => seed(withNotes: withNotes));
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(theme: theme, home: Scaffold(body: home)));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  testWidgets('a live workout card shows the last note greyed out', (tester) async {
    await pump(tester, LogSetCard(exerciseName: 'Bench Press', onAddSet: () {}, onFinish: (_) {}));
    expect(find.text('Last time: Paused reps, wide grip'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('with no past note the card still says Add note', (tester) async {
    await pump(tester, LogSetCard(exerciseName: 'Bench Press', onAddSet: () {}, onFinish: (_) {}), withNotes: false);
    expect(find.text('Add note'), findsOneWidget);
    await teardown(tester);
  });

  for (final dark in [false, true]) {
    testWidgets('notes screen lists every note, newest first (${dark ? 'dark' : 'light'})', (tester) async {
      await pump(tester, const ExerciseNotesScreen(exerciseName: 'Bench Press'),
          theme: dark ? ThemeData.dark() : ThemeData.light());
      expect(tester.takeException(), isNull);
      final newer = tester.getTopLeft(find.text('Paused reps, wide grip'));
      final older = tester.getTopLeft(find.text('Shoulder twinge'));
      expect(newer.dy, lessThan(older.dy));
      await teardown(tester);
    });
  }

  testWidgets('notes screen empty state', (tester) async {
    await pump(tester, const ExerciseNotesScreen(exerciseName: 'Bench Press'), withNotes: false);
    expect(find.textContaining('No notes yet'), findsOneWidget);
    await teardown(tester);
  });
}
