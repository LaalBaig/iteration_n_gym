import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/screens/exercises_tab_landing.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  ExercisePick? asked;
  String? opened;

  Future<void> wait(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();
  }

  /// [exercises]: name, category, days since it was done, deleted.
  Future<void> open(WidgetTester tester, List<(String, String, int?, bool)> exercises) async {
    asked = null;
    opened = null;
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      for (final (name, category, days, isDeleted) in exercises) {
        await db.addExerciseWithMuscles(
          ExercisesCompanion.insert(
            id: name == 'Hip Thing' ? 'custom_1' : name, name: name, category: category, lastLog: '', isDeleted: Value(isDeleted),
          ),
          [category],
        );
        if (days == null) continue;
        // Two workouts: only the last one counts.
        for (final d in [days + 50, days]) {
          final id = '$name$d';
          await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: DateTime.now().subtract(Duration(days: d))));
          await db.insertExerciseLog(ExerciseLogsCompanion.insert(
            workoutId: id, exerciseId: Value(name == 'Hip Thing' ? 'custom_1' : name), exerciseName: name, setNumber: 1, weight: 1, reps: 1,
          ));
        }
      }
    });
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: ExercisesTab())),
      GoRoute(path: '/exercise_page/:name', builder: (_, state) {
        opened = state.pathParameters['name'];
        return const Scaffold();
      }),
      GoRoute(path: '/recently_deleted', builder: (_, _) => const Scaffold(body: Text('deleted page'))),
      GoRoute(path: '/add_exercise', builder: (context, state) {
        asked = state.extra as ExercisePick;
        return Scaffold(
          body: TextButton(
            onPressed: () => context.pop([CatalogExercise(id: 'x', name: 'X', category: 'Chest', muscles: const [])]),
            child: const Text('pick'),
          ),
        );
      }),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await wait(tester);
    await wait(tester); // two streams, one after the other
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  const list = [
    ('Plank', 'Core', null, false),
    ('Squat', 'Quads', 6, false),
    ('Leg Curl', 'Hamstrings', 7, false),
    ('Bicep Curls', 'Biceps', 27, false),
    ('Hip Thing', 'Glutes', 28, false),
    ('Crunch', 'Core', null, false),
    ('Hack Squat', 'Quads', 3, true),
  ];

  test('last use: whole days, whatever the clock says', () {
    final now = DateTime(2026, 3, 30, 1); // after the change to summer time
    expect(LastUse.of(DateTime(2026, 3, 24, 0, 30), now), LastUse.week);
    expect(LastUse.of(DateTime(2026, 3, 23, 23), now), LastUse.month);
    expect(LastUse.of(DateTime(2026, 3, 3), now), LastUse.month);
    expect(LastUse.of(DateTime(2026, 3, 2, 23), now), LastUse.earlier);
    expect(LastUse.of(null, now), LastUse.never);
  });

  testWidgets('by last use, newest first', (tester) async {
    await open(tester, list);
    final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList();
    final order = ['Last 7 days', 'Squat', 'Last 4 weeks', 'Leg Curl', 'Bicep Curls', 'Earlier', 'Hip Thing', 'Not done yet', 'Crunch', 'Plank'];
    expect(texts.where(order.contains), order);
    expect(find.text('Yours · Glutes'), findsOneWidget);
    expect(find.text('Hack Squat'), findsNothing);

    await tester.tap(find.text('Leg Curl'));
    await wait(tester);
    expect(opened, 'Leg Curl');
    await close(tester);
  });

  testWidgets('search in names and muscles, a muscle group, and on to all exercises', (tester) async {
    await open(tester, list);
    await tester.enterText(find.byType(TextField), 'curl');
    await tester.pumpAndSettle();
    expect(find.text('Leg Curl'), findsOneWidget);
    expect(find.text('Bicep Curls'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
    await tester.enterText(find.byType(TextField), 'quads');
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);

    await tester.tap(find.text('All muscles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arms'));
    await tester.pumpAndSettle();
    expect(find.text('No “quads” in your list'), findsOneWidget);
    await tester.tap(find.text('Look in all exercises'));
    await wait(tester);
    expect((asked!.target, asked!.query, asked!.group), (PickFor.exercises, 'quads', 'Arms'));
    await tester.tap(find.text('pick'));
    await wait(tester);
    expect(find.text('X added'), findsOneWidget);
    expect(find.text('All muscles'), findsOneWidget); // the list shows everything again
    expect(find.text('Squat'), findsOneWidget);
    await close(tester);
  });

  testWidgets('swipe deletes with Undo; the bin shows only when it has something', (tester) async {
    await open(tester, list.take(3).toList());
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    await tester.drag(find.text('Squat'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await wait(tester);
    expect(find.text('Squat'), findsNothing);
    expect(find.text('Moved to Recently deleted'), findsOneWidget);
    expect(find.bySemanticsLabel('Recently deleted, 1 exercise'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await wait(tester);
    await wait(tester);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

    // And once more: the row really is a new one.
    await tester.drag(find.text('Squat'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await wait(tester);
    await tester.tap(find.bySemanticsLabel('Recently deleted, 1 exercise'));
    await wait(tester);
    expect(find.text('deleted page'), findsOneWidget);
    await close(tester);
  });

  testWidgets('empty: one button, no search', (tester) async {
    await open(tester, const [('Hack Squat', 'Quads', null, true)]);
    expect(find.text('No exercises yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Add'), findsNothing);
    expect(find.bySemanticsLabel('Recently deleted, 1 exercise'), findsOneWidget);
    await tester.tap(find.text('Add exercises'));
    await wait(tester);
    expect(asked!.target, PickFor.exercises);
    await close(tester);
  });
}
