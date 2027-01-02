import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/screens/save_workout_screen.dart';
import 'package:gym_app_winter/screens/workout_detail_screen.dart';
import 'package:gym_app_winter/screens/workout_summary_screen.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Finish → save → summary, with the real routes' pages.
void main() {
  final manager = WorkoutManager();
  late AppDatabase db;
  late Directory dir;

  Future<void> settle(WidgetTester tester, [Future<void> Function()? act]) async {
    await tester.runAsync(() async {
      await act?.call();
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();
  }

  Future<void> pumpSave(WidgetTester tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = await Directory.systemTemp.createTemp('save_workout_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      manager.startWorkout();
      manager.setStartTime(DateTime.now().subtract(const Duration(minutes: 24)));
      manager.addExercise(Exercise(id: 'b', name: 'Bench Press', lastLog: '', category: 'Chest'));
      manager.addLogsForExercise('Bench Press', [
        {'weight': 80, 'reps': 8, 'isCompleted': 1},
        {'weight': 80, 'reps': 7, 'isCompleted': 0},
        {'weight': 80, 'reps': 8, 'isCompleted': 0, 'isPrefilled': 1},
      ]);
      await tester.pumpWidget(MaterialApp.router(
        theme: AppTheme.of(Brightness.dark),
        routerConfig: GoRouter(
          initialLocation: '/save_workout',
          routes: [
            GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('home'))),
            GoRoute(path: '/save_workout', builder: (_, _) => const SaveWorkoutScreen()),
            GoRoute(
              path: '/workout_summary/:id',
              builder: (_, state) => WorkoutSummaryScreen(workoutId: state.pathParameters['id']!),
            ),
            GoRoute(path: '/workout/:id', builder: (_, state) => WorkoutDetailScreen(workoutId: state.pathParameters['id']!)),
          ],
        ),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // See log_set_card_test.dart.
    var drained = false;
    WorkoutDraftStore().load().whenComplete(() => drained = true);
    for (var i = 0; i < 500 && !drained; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await tester.runAsync(() async {
      if (manager.isActive) await manager.discardWorkout();
      await WorkoutDraftStore().load();
      await db.close();
      await dir.delete(recursive: true);
    });
  }

  testWidgets('says what is saved, saves it, and shows the summary', (tester) async {
    await pumpSave(tester);
    expect(find.text('1 set is not done. It will not be saved.'), findsOneWidget);
    expect(find.text('1 set without a tick is saved, because you typed the numbers.'), findsOneWidget);
    expect(find.text('24 min'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Felt strong ');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    await settle(tester, () => tester.tap(find.text('Save workout').last));
    await settle(tester);
    expect(find.text('First workout done'), findsOneWidget);
    expect(find.text('80 kg × 8, 7'), findsOneWidget);

    final workouts = await tester.runAsync(() => db.watchAllWorkouts().first);
    expect(workouts!.single.description, 'Felt strong');
    expect(workouts.single.endTime!.difference(workouts.single.startTime).inMinutes, 24);

    await settle(tester, () => tester.tap(find.text('View or edit')));
    expect(find.byType(WorkoutDetailScreen), findsOneWidget);

    // Deleted there: nothing is left to sum up.
    await settle(tester, () => db.deleteWorkout(workouts.single.id));
    await settle(tester);
    expect(find.text('home'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a new duration moves the end, a new start moves both', (tester) async {
    await pumpSave(tester);
    Future<void> wheel(String row, String column, double by) async {
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(ValueKey(column)), Offset(0, by));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    await wheel('Duration', 'hours', -44); // one hour more
    expect(find.text('1 h 24 min'), findsOneWidget);
    await wheel('Start', 'day', 88); // two days earlier
    expect(find.text('1 h 24 min'), findsOneWidget);

    await settle(tester, () => tester.tap(find.text('Save workout').last));
    await settle(tester);
    final workout = (await tester.runAsync(() => db.watchAllWorkouts().first))!.single;
    expect(workout.endTime!.difference(workout.startTime).inMinutes, 84);
    expect(DateTime.now().difference(workout.startTime).inHours, inInclusiveRange(47, 50));
    await teardown(tester);
  });

  testWidgets('a start later than now cannot be saved', (tester) async {
    await pumpSave(tester);
    await tester.tap(find.text('Duration'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('24 min'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final started = now.subtract(const Duration(minutes: 24));
    // Near midnight a later hour on that day can be in the past.
    if (DateUtils.isSameDay(now, started) && started.hour % 12 != 11) {
      await tester.drag(find.byKey(const ValueKey('hour')), const Offset(0, -44));
      await tester.pumpAndSettle();
      expect(find.text('This time is later than now.'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Workout started at'), findsOneWidget); // still open
    }
    await teardown(tester);
  });

  testWidgets('"Discard workout" asks first', (tester) async {
    await pumpSave(tester);
    await tester.tap(find.text('Discard workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep training'));
    await tester.pumpAndSettle();
    expect(manager.isActive, isTrue);
    await tester.tap(find.text('Discard workout'));
    await tester.pumpAndSettle();
    await settle(tester, () => tester.tap(find.text('Discard workout').last));
    expect(manager.isActive, isFalse);
    expect(find.text('home'), findsOneWidget);
    await teardown(tester);
  });
}
