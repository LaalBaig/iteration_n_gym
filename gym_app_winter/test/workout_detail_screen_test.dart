import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/workout_detail_screen.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  // Drift does real async work, so seeding, settling and closing all run
  // under runAsync, outside the widget tester's fake clock. Streams must
  // close synchronously or close() waits on a timer the fake clock owns.
  Future<void> seed() async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
    DatabaseService().db = db;
    await db.insertWorkout(WorkoutsCompanion.insert(
      id: 'w1',
      startTime: DateTime(2026, 11, 3, 18),
      endTime: Value(DateTime(2026, 11, 3, 19, 5)),
      description: const Value('Good session'),
    ));
    await db.insertExerciseLog(ExerciseLogsCompanion.insert(
      workoutId: 'w1', exerciseName: 'Bench Press', setNumber: 1, weight: 60, reps: 8,
    ));
    await db.insertExerciseLog(ExerciseLogsCompanion.insert(
      workoutId: 'w1', exerciseName: 'Plank', setNumber: 1, weight: 0, reps: 0, time: const Value(90),
    ));
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  Future<void> pumpScreen(WidgetTester tester, {ThemeData? theme, bool startEditing = false}) async {
    await tester.runAsync(seed);
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: WorkoutDetailScreen(workoutId: 'w1', startEditing: startEditing),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  testWidgets('shows the workout and its sets, then opens the editor', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Tuesday, Nov 3, 2026'), findsOneWidget);
    expect(find.text('Good session'), findsOneWidget);
    expect(find.text('60kg x 8'), findsOneWidget);
    expect(find.text('01:30'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Edit'));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();

    expect(find.text('Edit Workout'), findsOneWidget);
    expect(find.byType(LogSetCard), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('the pencil route opens straight in Edit mode', (tester) async {
    await pumpScreen(tester, startEditing: true);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(find.text('Edit Workout'), findsOneWidget);
    expect(find.byType(LogSetCard), findsNWidgets(2));
    await teardown(tester);
  });

  testWidgets('renders in dark mode', (tester) async {
    await pumpScreen(tester, theme: ThemeData.dark());
    expect(find.text('Bench Press'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });
}
