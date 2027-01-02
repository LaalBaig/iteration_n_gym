import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/workout_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  Future<void> wait(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> pump(WidgetTester tester, List<(String, DateTime, String)> workouts) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      for (final (id, start, exercise) in workouts) {
        await db.insertWorkout(WorkoutsCompanion.insert(
          id: id, startTime: start, endTime: Value(start.add(const Duration(minutes: 50))),
        ));
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: id, exerciseName: exercise, setNumber: 1, weight: 60, reps: 8,
        ));
      }
    });
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const WorkoutHistoryScreen()),
      GoRoute(path: '/workout/:id', builder: (_, state) => Scaffold(body: Text('workout ${state.pathParameters['id']}'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await wait(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  final workouts = [
    ('a', DateTime(2026, 5, 20, 18), 'Squat'),
    ('b', DateTime(2026, 5, 20, 8), 'Bench Press'),
    ('c', DateTime(2026, 5, 4, 18), 'Deadlift'),
    ('d', DateTime(2026, 3, 1, 18), 'Squat'),
  ];

  testWidgets('no workouts: no search and no calendar', (tester) async {
    await pump(tester, []);
    expect(find.text('No workouts yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.bySemanticsLabel('Find a day'), findsNothing);
    await close(tester);
  });

  testWidgets('months, search and clear', (tester) async {
    await pump(tester, workouts);
    expect(find.text('May 2026'), findsOneWidget);
    expect(find.text('3 workouts'), findsOneWidget);
    expect(find.text('6:00 PM · 50 min · 1 set'), findsNWidgets(3));

    await tester.enterText(find.byType(TextField), 'squat');
    await tester.pumpAndSettle();
    expect(find.text('60 kg × 8'), findsNWidgets(2)); // its sets, in place of time and length
    expect(find.text('Deadlift'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No workout found'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Deadlift'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the calendar opens on the latest workout, and a day opens its workout', (tester) async {
    await pump(tester, workouts);
    await tester.tap(find.bySemanticsLabel('Find a day'));
    await tester.pumpAndSettle();
    expect(find.text('3 workouts. Tap a day to open it.'), findsOneWidget);

    // Two workouts on the 20th: both are listed.
    await tester.tap(find.bySemanticsLabel('May 20, 2 workouts, show them'));
    await tester.pumpAndSettle();
    expect(find.text('8:00 AM · 50 min · 1 set'), findsNWidgets(2));

    await tester.tap(find.bySemanticsLabel('Month before'));
    await tester.pumpAndSettle();
    expect(find.text('No workouts in this month.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Month before'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Month before')); // nothing earlier
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('March 1, open workout'));
    await tester.pumpAndSettle();
    expect(find.text('workout d'), findsOneWidget);
    await close(tester);
  });
}
