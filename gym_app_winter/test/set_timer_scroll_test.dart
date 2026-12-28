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
import 'package:gym_app_winter/palette/color_scheme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backlog FT-02, on the real workout screen: its list throws cards away when
/// they scroll out of view.
void main() {
  testWidgets('a set timer keeps running while its card is scrolled away', (tester) async {
    tester.view.physicalSize = const Size(440 * 3, 956 * 3); // iPhone 17 Pro Max
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final manager = WorkoutManager();
    late AppDatabase db;
    late Directory dir;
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
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: const [
          RestTimerTheme(
            buttonActiveBg: Colors.blue,
            buttonInactiveBg: Colors.blue,
            buttonActiveTextColor: Colors.white,
            buttonInactiveTextColor: Colors.white,
            popupBg: Colors.white,
            popupTextColor: Colors.black,
            trackColor: Colors.grey,
            arcColor: Colors.blue,
            adjustBtnBg: Colors.grey,
            adjustBtnTextColor: Colors.black,
          ),
        ]),
        // The test font is twice as wide as the real one; don't overflow.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(0.5)),
          child: child!,
        ),
        home: const ActiveWorkoutScreen(),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    expect(find.byIcon(Icons.stop), findsOneWidget);

    final list = find.byType(ListView).first;
    for (var round = 0; round < 2; round++) {
      await tester.drag(list, const Offset(0, -2500));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Plank', skipOffstage: false), findsNothing); // really gone
      expect(manager.getLogsForExercise('Plank')!.single['runningSinceMs'], since);

      await tester.drag(list, const Offset(0, 5000));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.stop), findsOneWidget);
      expect(find.textContaining(RegExp(r'^00:2\d\.\d\d / 05:00$'), findRichText: true), findsOneWidget);
    }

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
