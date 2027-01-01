import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/screens/active_workout_screen.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_theme.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final manager = WorkoutManager();
  late AppDatabase db;
  late Directory dir;

  // The test font's letters are far wider than real ones; fit is measured here.
  setUpAll(() async {
    final font = FontLoader('DM Sans');
    for (final weight in [400, 500, 600, 700, 800]) {
      font.addFont(File('assets/fonts/DMSans-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await font.load();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    int exercises = 4,
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.dark,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    ResponsiveHelper.screenWidth = size.width;
    ResponsiveHelper.screenHeight = size.height;
    addTearDown(() {
      tester.view.reset();
      ResponsiveHelper.screenWidth = 390;
      ResponsiveHelper.screenHeight = 844;
    });
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      dir = await Directory.systemTemp.createTemp('active_workout_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      manager.startWorkout();
      for (var i = 0; i < exercises; i++) {
        manager.addExercise(Exercise(id: 'e$i', name: 'Lift $i', lastLog: '', category: 'Chest'));
        manager.addLogsForExercise('Lift $i', [
          for (var s = 0; s < 4; s++) {'weight': 82.5, 'reps': 10, 'isCompleted': s == 0 ? 1 : 0, if (s > 0) 'isPrefilled': 1},
        ]);
      }
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.of(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const ActiveWorkoutScreen(),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    RestTimerNotifier().cancel();
    await tester.pumpWidget(const SizedBox());
    // See log_set_card_test.dart.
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

  Future<void> settle(WidgetTester tester) => tester.pump(const Duration(milliseconds: 600)).then((_) => tester.pump());

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
    await settle(tester);
  }

  testWidgets('without exercises it offers only to add one or to discard', (tester) async {
    await pumpScreen(tester, exercises: 0);
    expect(find.text('What do you train first?'), findsOneWidget);
    expect(find.text('No sets yet'), findsOneWidget);
    expect(find.text('Add exercise'), findsOneWidget);
    expect(find.text('Finish'), findsNothing);
    await tap(tester, find.text('Discard workout'));
    expect(find.text('Discard this workout?'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the exercises sheet jumps to an exercise', (tester) async {
    await pumpScreen(tester);
    expect(find.text('4 sets · 3,300 kg'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Lift 3')).dy, greaterThan(844));
    await tap(tester, find.text('Exercises'));
    expect(find.text('1 of 4 sets done'), findsNWidgets(4));
    await tap(tester, find.text('Lift 3').last);
    expect(tester.getTopLeft(find.text('Lift 3')).dy, lessThan(700));
    await teardown(tester);
  });

  testWidgets('dragging a handle one row down changes the order', (tester) async {
    await pumpScreen(tester);
    await tap(tester, find.text('Exercises'));
    final drag = await tester.startGesture(tester.getCenter(find.byIcon(Icons.drag_handle_rounded).first));
    for (var i = 0; i < 9; i++) {
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();
    await settle(tester);
    expect(manager.activeExercises.map((e) => e.name), ['Lift 1', 'Lift 0', 'Lift 2', 'Lift 3']);
    await teardown(tester);
  });

  testWidgets('a removed exercise comes back with Undo', (tester) async {
    await pumpScreen(tester);
    await tap(tester, find.byIcon(Icons.more_horiz_rounded).first);
    await tap(tester, find.text('Remove exercise'));
    expect(find.text('Lift 0'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(manager.activeExercises.first.name, 'Lift 0');
    expect(find.text('Lift 0'), findsOneWidget);
    expect(manager.getLogsForExercise('Lift 0'), hasLength(4));
    await teardown(tester);
  });

  testWidgets('the bar starts a rest, changes it and ends it', (tester) async {
    await pumpScreen(tester);
    await tap(tester, find.text('Rest'));
    expect(find.text('Exercises'), findsNothing);
    final left = RestTimerNotifier().remainingTime;
    await tap(tester, find.text('+15'));
    expect(RestTimerNotifier().remainingTime, greaterThanOrEqualTo(left + 14));
    await tap(tester, find.text('Skip'));
    expect(RestTimerNotifier().isRunning, isFalse);
    expect(find.text('Exercises'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the start time can be corrected', (tester) async {
    await pumpScreen(tester, exercises: 1);
    await tap(tester, find.byIcon(Icons.edit_outlined));
    expect(find.text('Workout time: 0 min'), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('hour')), const Offset(0, 44)); // an hour earlier
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save'));
    // Not at 12 o'clock: there the wheel goes on in the same half of the day.
    if (TimeOfDay.now().hourOfPeriod != 0) {
      expect(manager.elapsedSeconds ~/ 60, inInclusiveRange(60, 61));
    }
    await teardown(tester);
  });

  test('a start later than now was yesterday', () {
    final now = DateTime(2026, 3, 1, 0, 20);
    expect(startAt(const TimeOfDay(hour: 23, minute: 50), now), DateTime(2026, 2, 28, 23, 50));
    expect(startAt(const TimeOfDay(hour: 0, minute: 5), now), DateTime(2026, 3, 1, 0, 5));
    expect(startAt(const TimeOfDay(hour: 0, minute: 20), now), now);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits an iPhone SE with larger text while resting (${brightness.name})', (tester) async {
      await pumpScreen(tester, size: const Size(320, 568), brightness: brightness, textScale: 1.3);
      RestTimerNotifier().start();
      await settle(tester);
      expect(tester.takeException(), isNull);
      await teardown(tester);
    });
  }
}
