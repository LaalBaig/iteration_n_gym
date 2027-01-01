import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/palette/color_scheme.dart';
import 'package:gym_app_winter/screens/custom_exercise_screen.dart';
import 'package:gym_app_winter/screens/exercise_page.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _longName = 'Single Arm Half Kneeling Cable Lateral Raise Hold'; // 49 of 50

const _timerTheme = RestTimerTheme(
  buttonActiveBg: Colors.indigo,
  buttonInactiveBg: Colors.indigo,
  buttonActiveTextColor: Colors.white,
  buttonInactiveTextColor: Colors.white,
  popupBg: Colors.white,
  popupTextColor: Colors.black,
  trackColor: Colors.grey,
  arcColor: Colors.indigo,
  adjustBtnBg: Colors.grey,
  adjustBtnTextColor: Colors.black,
);

void main() {
  final manager = WorkoutManager();
  late AppDatabase db;
  late Directory dir;

  Future<void> settle(WidgetTester tester, [Future<void> Function()? action]) async {
    await tester.runAsync(() async {
      await action?.call();
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// The exercise page of custom exercise [name]. The view is wide because the
  /// test font is about twice as wide as the real one.
  Future<void> pumpPage(WidgetTester tester, {String name = 'Wall Sit', String id = 'custom_1', bool dark = false, int? loggedSeconds}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1600);
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: '/page', routes: [
      GoRoute(path: '/page', builder: (_, _) => ExercisePage(exerciseName: name)),
      GoRoute(path: '/custom', builder: (_, state) => CustomExerciseScreen(exercise: state.extra as Exercise?)),
    ]);
    addTearDown(router.dispose);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = await Directory.systemTemp.createTemp('exercise_page_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      await db.addExerciseWithMuscles(
        ExercisesCompanion.insert(
          id: id, name: name, category: 'Quads', lastLog: '',
          exerciseType: const Value('Bodyweight'), trackingType: const Value('Time based'),
        ),
        ['Quads', 'Glutes'],
      );
      // Before the page exists: a write would wait for its queries.
      if (loggedSeconds != null) {
        await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2026)));
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: 'w', exerciseId: Value(id), exerciseName: name, setNumber: 1,
          weight: 0, reps: 0, time: Value(loggedSeconds),
        ));
      }
    });
    await settle(tester, () => tester.pumpWidget(MaterialApp.router(
          theme: (dark ? ThemeData.dark() : ThemeData.light()).copyWith(extensions: const [_timerTheme]),
          routerConfig: router,
        )));
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    var drained = false;
    WorkoutDraftStore().load().whenComplete(() => drained = true);
    for (var i = 0; i < 500 && !drained; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await tester.runAsync(() async {
      await manager.discardWorkout();
      await WorkoutDraftStore().load();
      await db.close();
      await dir.delete(recursive: true);
    });
  }

  testWidgets('"Log Exercise" stores a timed set as time, and it shows in history', (tester) async {
    await pumpPage(tester);
    // One minute, entered as done.
    await tester.ensureVisible(find.text('–').last);
    await tester.tap(find.text('–').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('minutes')), const Offset(0, -44));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log as done'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Log Exercise'));
    await tester.tap(find.text('Log Exercise'));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.widgetWithText(ElevatedButton, 'Log Exercise')));

    final items = (await tester.runAsync(() => db.watchWorkoutsWithLogs().first))!;
    expect(items.single.workout.isStandalone, isTrue);
    final log = items.single.logs.single;
    expect((log.time, log.weight, log.exerciseId), (60, 0, 'custom_1'));
    final row = await tester.runAsync(() => (db.select(db.exercises)).getSingle());
    expect(row!.lastLog, isNotEmpty);
    await teardown(tester);
  });

  for (final dark in [false, true]) {
    testWidgets('editing renames the exercise on the page and in the active workout (${dark ? 'dark' : 'light'})',
        (tester) async {
      await pumpPage(tester, dark: dark);
      // Started from a routine: its id is not the catalog's.
      manager.startWorkout();
      manager.addExercise(model.Exercise(id: 'r_1', name: 'Wall Sit', lastLog: '', category: 'Quads', trackingType: 'Time based'));
      manager.addLogsForExercise('Wall Sit', [{'weight': 0, 'reps': 0, 'time': 30, 'isCompleted': 1}]);

      await settle(tester, () => tester.tap(find.byTooltip('Edit exercise')));
      await tester.pumpAndSettle();
      expect(find.text('Edit Custom Exercise'), findsOneWidget);
      expect(find.text('Time-based?'), findsOneWidget); // open, as it is timed
      expect(find.text('Quads (main)'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Wall Squat Hold');
      final calves = find.text('Calves');
      await tester.ensureVisible(calves);
      await tester.pumpAndSettle();
      await tester.tap(calves);
      await tester.pump();
      await settle(tester, () => tester.tap(find.text('Save changes')));
      await tester.pumpAndSettle();

      expect(find.text('Wall Squat Hold'), findsOneWidget);
      expect(find.text('Wall Sit'), findsNothing);
      final muscles = await tester.runAsync(() => db.getMusclesForExercise('custom_1'));
      expect(muscles!.map((m) => m.muscle.name), ['Quads', 'Glutes', 'Calves']);
      expect(manager.activeExercises.single.name, 'Wall Squat Hold');
      expect(manager.activeExercises.single.trackingType, 'Time based');
      expect(manager.completedExerciseNames, ['Wall Squat Hold']);
      expect(tester.takeException(), isNull);

      // Finishing links the set to the renamed exercise, not to a new one.
      // Close the page first: its queries run on the fake clock and would
      // block the database for the real-time work below.
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      await tester.runAsync(() => manager.finishWorkout());
      final rows = await tester.runAsync(() => db.select(db.exercises).get());
      expect(rows!.map((r) => r.id), ['custom_1']);
      final logs = await tester.runAsync(() => db.getLogsForExercise('Wall Squat Hold'));
      expect(logs!.single.time, 30);
      await teardown(tester);
    });
  }

  testWidgets('changing the type warns, keeps old sets, and is refused during a workout', (tester) async {
    await pumpPage(tester, loggedSeconds: 45);
    Future<void> openAndPickWeights() async {
      await settle(tester, () => tester.tap(find.byTooltip('Edit exercise')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      await settle(tester, () => tester.tap(find.text('Save changes')));
      await tester.pumpAndSettle();
    }

    Future<Exercise> row() async => (await tester.runAsync(() => db.select(db.exercises).getSingle()))!;

    manager.startWorkout();
    manager.addExercise(model.Exercise(id: 'r', name: 'Wall Sit', lastLog: '', category: 'Quads', trackingType: 'Time based'));
    await openAndPickWeights();
    expect(find.textContaining('in the active workout'), findsOneWidget);
    expect(find.textContaining('Change the type'), findsNothing);
    manager.removeExercise('Wall Sit');

    // Cancel changes nothing and stays on the screen.
    await settle(tester, () => tester.tap(find.text('Save changes')));
    await tester.pumpAndSettle();
    expect(find.text('Change the type to weights?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await row()).trackingType, 'Time based');

    await settle(tester, () => tester.tap(find.text('Save changes')));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Change type')));
    await tester.pumpAndSettle();
    await settle(tester);

    expect((await row()).trackingType, 'Weight based');
    expect(find.text('kg'), findsOneWidget); // the set card follows
    expect(find.textContaining('00:45'), findsWidgets); // the old set still reads as a time
    expect(find.text('Start logging to see progress'), findsOneWidget); // the chart starts again
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('a name another exercise, routine or the workout uses is refused', (tester) async {
    await pumpPage(tester);
    await tester.runAsync(() async {
      await db.addExercise(ExercisesCompanion.insert(id: 'custom_2', name: 'Step Up', category: 'Quads', lastLog: ''));
      await db.addExercise(ExercisesCompanion.insert(
        id: 'custom_3', name: 'Old Move', category: 'Quads', lastLog: '', isDeleted: const Value(true),
      ));
      await db.insertRoutine('R', [{'name': 'Squat (Barbell)', 'category': 'Legs', 'sets': '[]'}]);
    });
    manager.startWorkout();
    manager.addExercise(model.Exercise(id: 'x', name: 'Zercher March', lastLog: '', category: 'Legs'));
    await settle(tester, () => tester.tap(find.byTooltip('Edit exercise')));
    await tester.pumpAndSettle();

    for (final (name, message) in [
      ('step up', 'already exists'),
      ('Bench Press', 'already exists'), // in the catalog
      ('Old Move', 'deleted exercise'),
      ('squat (barbell)', 'already used'),
      ('Zercher March', 'already used'),
    ]) {
      await tester.enterText(find.byType(TextField), name);
      await settle(tester, () => tester.tap(find.text('Save changes')));
      expect(find.textContaining(message), findsOneWidget, reason: name);
      expect(find.text('Edit Custom Exercise'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(TextField))).removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }

    // Only the case of its own name: fine.
    await tester.enterText(find.byType(TextField), 'WALL SIT');
    await settle(tester, () => tester.tap(find.text('Save changes')));
    await tester.pumpAndSettle();
    expect(find.text('WALL SIT'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('catalog exercises have no edit button, and long names wrap', (tester) async {
    await pumpPage(tester, id: 'ex_1', name: _longName);
    expect(find.byTooltip('Edit exercise'), findsNothing);
    final title = tester.renderObject<RenderParagraph>(find.text(_longName));
    expect(title.didExceedMaxLines, isFalse);
    expect(title.size.height, greaterThan(30)); // more than one line
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });
}
