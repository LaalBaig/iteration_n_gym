import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/screens/active_workout_screen.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backlog FT-02, on the real workout screen.
void main() {
  testWidgets('a set timer keeps running while its card is out of view', (tester) async {
    tester.view.physicalSize = const Size(440 * 3, 956 * 3); // iPhone 17 Pro Max
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final manager = WorkoutManager();
    late AppDatabase db;
    late Directory dir;
    late Widget app;
    // Started 20 s ago, as pressing play then would have stored it.
    final since = DateTime.now().millisecondsSinceEpoch - 20000;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = await Directory.systemTemp.createTemp('set_timer_scroll_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      manager.startWorkout();
      manager.addExercise(Exercise(id: 'p', name: 'Plank', lastLog: '', category: 'Core', trackingType: 'Time Based'));
      manager.addLogsForExercise('Plank', [
        {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 300, 'runningSinceMs': since},
      ]);
      for (var i = 0; i < 8; i++) {
        manager.addExercise(Exercise(id: 'e$i', name: 'Lift $i', lastLog: '', category: 'Chest'));
      }
      app = MaterialApp(
        // The test font is twice as wide as the real one; don't overflow.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(0.5)),
          child: child!,
        ),
        home: const ActiveWorkoutScreen(),
      );
      await tester.pumpWidget(app);
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    final time = find.textContaining(RegExp(r'^0:2\d of 5:00$'), findRichText: true);
    expect(time, findsOneWidget);
    expect(find.text('Stop Plank, set 1'), findsOneWidget);

    // Scrolled away and back.
    final list = find.byType(SingleChildScrollView).first;
    await tester.drag(list, const Offset(0, -2500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(manager.getLogsForExercise('Plank')!.single['runningSinceMs'], since);
    await tester.drag(list, const Offset(0, 5000));
    await tester.pump(const Duration(milliseconds: 100));
    expect(time, findsOneWidget);

    // Left and opened again: the card is made anew.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pump();
    expect(time, findsOneWidget);

    // The bar at the bottom stops it, and the rest starts.
    await tester.tap(find.text('Stop Plank, set 1'));
    await tester.pump();
    expect(manager.getLogsForExercise('Plank')!.single['isCompleted'], 1);
    expect(time, findsNothing);
    expect(find.text('Skip'), findsOneWidget);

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
  });
}
