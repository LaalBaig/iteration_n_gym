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
import 'package:gym_app_winter/screens/custom_exercise_screen.dart';
import 'package:gym_app_winter/screens/exercise_page.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _longName = 'Single Arm Half Kneeling Cable Lateral Raise Hold'; // 49 of 50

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
          theme: dark ? ThemeData.dark() : ThemeData.light(),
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

  Future<List<ExerciseLog>> logsOf(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.exerciseLogs).get()))!;

  testWidgets('"Log sets" stores a timed set as time, and Undo takes it back', (tester) async {
    await pumpPage(tester);
    expect(find.text('No sets yet'), findsOneWidget);
    await tester.tap(find.text('Log sets'));
    await tester.pumpAndSettle();
    // At the bottom, near the thumb.
    expect(tester.getBottomLeft(find.text('Save sets')).dy, greaterThan(1500));
    await tester.tap(find.text('Save sets')); // nothing entered
    await tester.pumpAndSettle();
    expect(find.text('Record a time for set 1 first'), findsOneWidget);

    // One minute, entered as done.
    await tester.tap(find.bySemanticsLabel('Target –, edit, set 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('minutes')), const Offset(0, -44));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log as done'));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Save 1 set')));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));

    final items = (await tester.runAsync(() => db.watchWorkoutsWithLogs().first))!;
    expect(items.single.workout.isStandalone, isTrue);
    final log = items.single.logs.single;
    expect((log.time, log.weight, log.exerciseId), (60, 0, 'custom_1'));
    final row = await tester.runAsync(() => (db.select(db.exercises)).getSingle());
    expect(row!.lastLog, isNotEmpty);
    expect(find.text('Save 1 set'), findsNothing); // closed
    expect(find.text('Your best'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Log it again to see your progress'), findsOneWidget);

    await settle(tester, () => tester.tap(find.text('Undo')));
    await settle(tester);
    expect(await logsOf(tester), isEmpty);
    expect(find.text('No sets yet'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('"Log sets" stays apart from a workout with the same exercise, and keeps what was entered', (tester) async {
    await pumpPage(tester, loggedSeconds: 45);
    manager.startWorkout();
    manager.addExercise(model.Exercise(id: 'r', name: 'Wall Sit', lastLog: '', category: 'Quads', trackingType: 'Time based'));
    manager.addLogsForExercise('Wall Sit', [{'weight': 0, 'reps': 0, 'time': 30, 'isCompleted': 1}]);

    await tester.tap(find.text('Log sets').last);
    await tester.pumpAndSettle();
    // Last time's 45 seconds are the target, not time done.
    expect(find.bySemanticsLabel('Target 0:45, edit, set 1'), findsOneWidget);
    expect(find.text('Save sets'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Target 0:45, edit, set 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log as done'));
    await tester.pumpAndSettle();
    expect(manager.getLogsForExercise('Wall Sit')!.single['time'], 30);
    expect(manager.completedSetsCount, 1);

    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log sets').last);
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Save 1 set')));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect([for (final l in await logsOf(tester)) l.time], [45, 45]);
    expect(manager.activeExercises.single.name, 'Wall Sit');
    expect(manager.getLogsForExercise('Wall Sit')!.single['time'], 30);
    await tester.pump(const Duration(seconds: 5)); // the message goes
    await tester.pumpAndSettle();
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

      await settle(tester, () => tester.tap(find.bySemanticsLabel('Edit exercise')));
      await tester.pumpAndSettle();
      expect(find.text('Edit exercise'), findsOneWidget);
      expect(find.textContaining('in your workout now'), findsOneWidget);
      expect(find.bySemanticsLabel('Main muscle: Quads, change'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Wall Squat Hold');
      tester.testTextInput.hide();
      await tester.tap(find.text('Also trains'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Calves'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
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
      await settle(tester, () => tester.tap(find.bySemanticsLabel('Edit exercise')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weight and reps'));
      await tester.pumpAndSettle();
      await settle(tester, () => tester.tap(find.text('Save changes')));
      await tester.pumpAndSettle();
    }

    Future<Exercise> row() async {
      // The page reads on the fake clock. Until it is done, a read here waits for ever.
      for (var i = 0; i < 5; i++) {
        await settle(tester);
      }
      return (await tester.runAsync(() => db.select(db.exercises).getSingle()))!;
    }

    manager.startWorkout();
    manager.addExercise(model.Exercise(id: 'r', name: 'Wall Sit', lastLog: '', category: 'Quads', trackingType: 'Time based'));
    await openAndPickWeights();
    // The choice did nothing, so there was nothing to ask.
    expect(find.textContaining('Change to'), findsNothing);
    expect((await row()).trackingType, 'Time based');
    manager.removeExercise('Wall Sit');
    await openAndPickWeights();

    // Keeping it changes nothing and stays on the screen.
    expect(find.text('Change to weight and reps?'), findsOneWidget);
    await settle(tester, () => tester.tap(find.text('Keep it as it was')));
    await tester.pumpAndSettle();
    expect((await row()).trackingType, 'Time based');

    await tester.tap(find.text('Weight and reps'));
    await tester.pump();
    await settle(tester, () => tester.tap(find.text('Save changes')));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Change and save')));
    await tester.pumpAndSettle();
    await settle(tester);

    expect((await row()).trackingType, 'Weight based');
    expect(find.text('0:45'), findsOneWidget); // the old set still reads as a time
    expect(find.text('Your best'), findsNothing); // and is no best weight
    expect(find.text('Log it again to see your progress'), findsOneWidget); // the chart starts again
    await tester.pump(const Duration(seconds: 5)); // the message goes
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log sets'));
    await tester.pumpAndSettle();
    expect(find.text('kg'), findsOneWidget); // the sheet follows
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
    await settle(tester, () => tester.tap(find.bySemanticsLabel('Edit exercise')));
    await tester.pumpAndSettle();

    for (final (name, message) in [
      ('step up', 'already in the app'),
      ('Bench Press', 'already in the app'), // in the catalog
      ('Old Move', 'in Recently deleted'),
      ('squat (barbell)', 'already used'),
      ('Zercher March', 'already used'),
    ]) {
      await tester.enterText(find.byType(TextField), name);
      await settle(tester, () => tester.tap(find.text('Save changes')));
      expect(find.textContaining(message), findsOneWidget, reason: name);
      expect(find.text('Edit exercise'), findsOneWidget);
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
    expect(find.bySemanticsLabel('Edit exercise'), findsNothing);
    final title = tester.renderObject<RenderParagraph>(find.text(_longName));
    expect(title.didExceedMaxLines, isFalse);
    expect(title.size.height, greaterThan(30)); // more than one line
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });
}
