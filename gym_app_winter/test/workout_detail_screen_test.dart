import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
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

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Runs [action], then lets Drift's real async work finish.
  Future<void> settle(WidgetTester tester, Future<void> Function() action) async {
    await tester.runAsync(() async {
      await action();
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> pumpScreen(WidgetTester tester, {ThemeData? theme}) async {
    tall(tester);
    await tester.runAsync(seed);
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: WorkoutDetailScreen(workoutId: 'w1'),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  testWidgets('shows the workout and its sets, then opens the editor', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Tuesday'), findsOneWidget);
    expect(find.text('November 3, 2026, 6:00 PM to 7:05 PM'), findsOneWidget);
    expect(find.text('1 h 5 min'), findsOneWidget);
    expect(find.text('480 kg'), findsOneWidget);
    expect(find.text('Good session'), findsOneWidget);
    expect(find.text('60 kg × 8'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Edit'));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();

    expect(find.text('Edit workout'), findsOneWidget);
    expect(find.text('Previous'), findsNothing);
    expect(find.byType(LogSetCard), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('a standalone log (same start and end) can be edited and saved', (tester) async {
    await tester.runAsync(() async {
      await seed();
      final at = DateTime(2026, 11, 3, 18);
      await (db.update(db.workouts)..where((t) => t.id.equals('w1')))
          .write(WorkoutsCompanion(startTime: Value(at), endTime: Value(at), isStandalone: const Value(true)));
      await tester.pumpWidget(const MaterialApp(home: WorkoutDetailScreen(workoutId: 'w1')));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    expect(find.text('November 3, 2026, 6:00 PM'), findsOneWidget);
    expect(find.text('Duration'), findsNothing);

    await settle(tester, () => tester.tap(find.text('Edit')));
    await settle(tester, () => tester.tap(find.text('Save changes')));
    expect(find.text('Changes saved'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('sets logged before a type change open and save as their old type', (tester) async {
    await tester.runAsync(() async {
      await seed();
      await db.addExercise(ExercisesCompanion.insert(
        id: 'custom_1', name: 'Bench Press', category: 'Chest', lastLog: '', trackingType: const Value('Time based'),
      ));
      await (db.update(db.exerciseLogs)..where((t) => t.exerciseName.equals('Bench Press')))
          .write(const ExerciseLogsCompanion(exerciseId: Value('custom_1'), loggedAs: Value('weighted')));
      await tester.pumpWidget(const MaterialApp(home: WorkoutDetailScreen(workoutId: 'w1')));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await settle(tester, () => tester.tap(find.text('Edit')));
    expect(tester.widget<LogSetCard>(find.byType(LogSetCard).first).variant, LogSetCardVariant.weighted);
    await settle(tester, () => tester.tap(find.text('Save changes')));

    final log = await tester.runAsync(
        () => (db.select(db.exerciseLogs)..where((t) => t.exerciseName.equals('Bench Press'))).getSingle());
    expect((log!.weight, log.reps, log.time, log.loggedAs), (60, 8, null, 'weighted'));
    await teardown(tester);
  });

  testWidgets('renders in dark mode', (tester) async {
    await pumpScreen(tester, theme: ThemeData.dark());
    expect(find.text('Bench Press'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  // The detail screen pushes /add_exercise; this stand-in picks one exercise.
  Future<void> pumpRouted(WidgetTester tester, {bool edit = true}) async {
    tall(tester);
    await tester.runAsync(seed);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, _) => Scaffold(body: TextButton(onPressed: () => context.push('/workout/w1'), child: const Text('open')))),
        GoRoute(path: '/exercise_page/:name', builder: (_, state) => Scaffold(body: Text('page of ${state.pathParameters['name']}'))),
        GoRoute(
          path: '/workout/:id',
          builder: (_, state) => WorkoutDetailScreen(workoutId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/add_exercise',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop([CatalogExercise(id: 'curl', name: 'Bicep Curl', category: 'Arms', muscles: const ['Biceps'])]),
              child: const Text('pick curl'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    });
    await tester.pump();
    await settle(tester, () => tester.tap(find.text('open')));
    await tester.pumpAndSettle();
    await settle(tester, () async {});
    if (edit) await settle(tester, () => tester.tap(find.text('Edit')));
  }

  Future<void> addCurl(WidgetTester tester) async {
    await settle(tester, () => tester.tap(find.text('Add exercises')));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('pick curl')));
    await tester.pumpAndSettle();
  }

  Future<void> saveWorkout(WidgetTester tester) async {
    await settle(tester, () => tester.tap(find.text('Save changes')));
    await tester.pump();
  }

  testWidgets('an exercise added to a past workout is saved with its catalog row', (tester) async {
    await pumpRouted(tester);
    await addCurl(tester);
    expect(find.byType(LogSetCard), findsNWidgets(3));

    final fields = find.descendant(of: find.byType(LogSetCard).last, matching: find.byType(TextField));
    await tester.enterText(fields.at(0), '20');
    await tester.enterText(fields.at(1), '10');
    await saveWorkout(tester);

    final curl = await tester.runAsync(() => (db.select(db.exerciseLogs)..where((t) => t.exerciseName.equals('Bicep Curl'))).getSingle());
    expect(curl!.weight, 20);
    expect(curl.reps, 10);
    expect(curl.exerciseId, 'curl');
    final row = await tester.runAsync(() => (db.select(db.exercises)..where((t) => t.id.equals('curl'))).getSingleOrNull());
    expect(row?.name, 'Bicep Curl');
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('an added exercise left empty writes nothing to the catalog', (tester) async {
    await pumpRouted(tester);
    await addCurl(tester);
    await saveWorkout(tester);

    final rows = await tester.runAsync(() => db.select(db.exercises).get());
    expect(rows!.where((r) => r.name == 'Bicep Curl'), isEmpty);
    final logs = await tester.runAsync(() => db.select(db.exerciseLogs).get());
    expect(logs!.map((l) => l.exerciseName), isNot(contains('Bicep Curl')));
    await teardown(tester);
  });

  testWidgets('exercise notes can be edited on a past workout', (tester) async {
    await pumpRouted(tester);
    await settle(tester, () => tester.tap(find.text('Add note').first));
    await tester.pumpAndSettle();
    await tester.enterText(find.byWidgetPredicate((w) => w is TextField && w.maxLength == 200), 'Paused reps');
    await settle(tester, () => tester.tap(find.text('Save note')));
    await tester.pumpAndSettle();
    expect(find.text('Paused reps'), findsOneWidget);

    await saveWorkout(tester);
    final bench = await tester.runAsync(() => (db.select(db.exerciseLogs)..where((t) => t.exerciseName.equals('Bench Press'))).getSingle());
    expect(bench!.notes, 'Paused reps');
    await teardown(tester);
  });

  testWidgets('an exercise opens its page', (tester) async {
    await pumpRouted(tester, edit: false);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('page of Bench Press'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('delete asks, leaves the page, and can be undone', (tester) async {
    await pumpRouted(tester, edit: false);
    Future<int> count() async => (await tester.runAsync(() => db.select(db.exerciseLogs).get()))!.length;

    await tester.tap(find.text('Delete workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep workout'));
    await tester.pumpAndSettle();
    expect(await count(), 2);

    await tester.tap(find.text('Delete workout'));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Delete workout').last));
    await tester.pumpAndSettle();
    expect(await count(), 0);
    expect(find.text('open'), findsOneWidget); // back where the user came from
    expect(find.text('Workout deleted'), findsOneWidget);

    await settle(tester, () => tester.tap(find.text('Undo')));
    expect(await count(), 2);
    await teardown(tester);
  });

  testWidgets('a removed exercise comes back with Undo; a change is not lost without a question', (tester) async {
    await pumpRouted(tester);
    await tester.tap(find.text('Remove').first);
    await tester.pumpAndSettle();
    expect(find.byType(LogSetCard), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.widget<LogSetCard>(find.byType(LogSetCard).first).exerciseName, 'Bench Press');

    await tester.tap(find.bySemanticsLabel('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit workout'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard changes'));
    await tester.pumpAndSettle();
    expect(find.text('60 kg × 8'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the start of a workout of years ago is not moved to last year', (tester) async {
    await tester.runAsync(() async {
      await seed();
      await (db.update(db.workouts)..where((t) => t.id.equals('w1'))).write(
          WorkoutsCompanion(startTime: Value(DateTime(2023, 5, 3, 18)), endTime: Value(DateTime(2023, 5, 3, 19))));
      tall(tester);
      await tester.pumpWidget(const MaterialApp(home: WorkoutDetailScreen(workoutId: 'w1')));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('May 3, 2023'), findsOneWidget);
    await teardown(tester);
  });
}
