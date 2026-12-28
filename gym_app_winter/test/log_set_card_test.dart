import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The live-workout card, wired to the real WorkoutManager.
void main() {
  final manager = WorkoutManager();
  late AppDatabase db;
  late Directory dir;

  Future<void> pumpCard(
    WidgetTester tester,
    String name,
    LogSetCardVariant variant,
    List<Map<String, dynamic>> sets, {
    String? trackingType,
  }) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = await Directory.systemTemp.createTemp('log_set_card_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      manager.startWorkout();
      manager.addExercise(Exercise(
        id: name, name: name, lastLog: '', category: 'Chest', trackingType: trackingType,
      ));
      manager.addLogsForExercise(name, sets);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LogSetCard(
              exerciseName: name,
              variant: variant,
              showLogButton: false,
              onAddSet: () {},
              onFinish: (_) {},
            ),
          ),
        ),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await manager.discardWorkout();
      await WorkoutDraftStore().load(); // drains the store's write queue
      await db.close();
      await dir.delete(recursive: true);
    });
  }

  Map<String, dynamic> routineSet() =>
      {'weight': 60, 'reps': 8, 'isCompleted': 0, 'isPrefilled': 1};

  Color? inputColor(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).style!.color;

  testWidgets('routine values are greyed out and get no PR badge until ticked', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet()]);
    final colors = Theme.of(tester.element(find.byType(LogSetCard))).colorScheme;

    expect(inputColor(tester), colors.onSurfaceVariant);
    expect(find.text('PR'), findsNothing);
    expect(manager.completedSetsCount, 0);

    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pump();

    expect(inputColor(tester), colors.onSurface);
    expect(find.text('PR'), findsOneWidget);
    expect(manager.completedSetsCount, 1);
    await teardown(tester);
  });

  testWidgets('editing a routine value makes the set count without a tick', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet()]);

    await tester.enterText(find.byType(TextField).first, '65');
    await tester.pump();

    expect(manager.completedSetsCount, 1);
    expect(manager.getLogsForExercise('Bench Press')!.single['weight'], 65);
    await teardown(tester);
  });

  testWidgets('stopSetTimers also stops the timer on the visible card', (tester) async {
    await pumpCard(
      tester,
      'Plank',
      LogSetCardVariant.timed,
      [
        {
          'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0,
          'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 45000,
        },
      ],
      trackingType: 'Time Based',
    );
    expect(find.byIcon(Icons.stop), findsOneWidget);

    manager.stopSetTimers();
    await tester.pump();

    expect(find.byIcon(Icons.stop), findsNothing);
    expect(find.textContaining('00:45'), findsOneWidget);
    expect(manager.completedSetsCount, 1);
    await teardown(tester);
  });
}
