import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/workout_tab.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/widgets/home_history_tile.dart';
import 'package:gym_app_winter/widgets/training_heatmap.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  // The test font's letters are far wider than real ones; fit is measured here.
  setUpAll(() async {
    final font = FontLoader('DM Sans');
    for (final weight in [400, 500, 600, 700, 800]) {
      font.addFont(File('assets/fonts/DMSans-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await font.load();
  });

  // See workout_detail_screen_test.dart for why DB work runs under runAsync.
  Future<void> seed({required bool withData}) async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
    DatabaseService().db = db;
    if (!withData) return;
    final now = DateTime.now();
    await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench Press', category: 'Chest', lastLog: ''));
    // Three days in each of the last two full weeks, plus today. Every workout
    // is heavier than the one before it.
    final days = [
      for (final week in [-2, -1])
        for (final day in [0, 2, 4]) weekStart(now, week).add(Duration(days: day, hours: 12)),
      now,
    ];
    for (final (i, at) in days.indexed) {
      final id = 'w$i';
      await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: at, endTime: Value(at.add(const Duration(hours: 1)))));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: id, exerciseId: const Value('bench'), exerciseName: 'Bench Press', setNumber: 1, weight: 100.0 + i, reps: 5,
      ));
    }
    await db.insertRoutine('Upper A', [
      {'name': 'Bench Press', 'category': 'Chest'},
    ]);
  }

  Future<void> pumpHome(WidgetTester tester, {ThemeData? theme, bool withData = true, double textScale = 1}) async {
    // iPhone SE, with ResponsiveHelper scaled as the app's init() would.
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    ResponsiveHelper.screenWidth = 320;
    ResponsiveHelper.screenHeight = 568;
    addTearDown(() {
      tester.view.reset();
      ResponsiveHelper.screenWidth = 390;
      ResponsiveHelper.screenHeight = 844;
    });
    await tester.runAsync(() => seed(withData: withData));
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: WorkoutsTab()),
      ));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  for (final (dark, textScale) in [(false, 1.0), (true, 1.0), (false, 1.15)]) {
    testWidgets('streak, routines and start button fit (${dark ? 'dark' : 'light'}, text ×$textScale)', (tester) async {
      await pumpHome(tester, theme: dark ? ThemeData.dark() : ThemeData.light(), textScale: textScale);
      expect(tester.takeException(), isNull);
      expect(find.byType(TrainingHeatmap), findsOneWidget);
      expect(find.textContaining('2 week streak', findRichText: true), findsOneWidget);
      expect(find.textContaining('this month'), findsOneWidget);
      // The first routine is above the start button, also on an SE with the
      // status bar (20) and the tab bar (60).
      final start = tester.getRect(find.text('Start workout'));
      expect(tester.getRect(find.text('Upper A')).bottom + 20 + 60, lessThan(start.top));
      expect(find.text('1 exercise · Bench Press'), findsOneWidget);
      await teardown(tester);
    });
  }

  testWidgets('the text for new users does not flash by while the history loads', (tester) async {
    await tester.runAsync(() => seed(withData: true));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WorkoutsTab())));
    expect(find.byType(TrainingHeatmap), findsOneWidget);
    expect(find.textContaining('Your training days show here.', findRichText: true), findsNothing);
    final height = tester.getSize(find.byType(HomeHistoryTile)).height;
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 week streak', findRichText: true), findsOneWidget);
    expect(tester.getSize(find.byType(HomeHistoryTile)).height, height);
    await teardown(tester);
  });

  testWidgets('a new user sees what the tile is for, and can add a ready-made routine', (tester) async {
    await pumpHome(tester, withData: false);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Your training days show here.', findRichText: true), findsOneWidget);
    expect(find.textContaining('streak', findRichText: true), findsNothing);
    expect(find.textContaining('record'), findsNothing);
    expect(find.text('Explore'), findsNothing);
    expect(find.text('See all ready-made routines'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Add').first);
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
    expect(find.text('Full Body Beginner'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a deleted routine comes back whole with Undo', (tester) async {
    await pumpHome(tester);
    final before = await tester.runAsync(() => db.select(db.routineExercises).get());
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Delete routine'));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(find.text('Upper A'), findsNothing);
    expect(await tester.runAsync(() => db.select(db.routines).get()), isEmpty);

    await tester.runAsync(() async {
      await tester.tap(find.text('Undo'));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(find.text('Upper A'), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.routineExercises).get()), before);
    await teardown(tester);
  });

  testWidgets('during a minimized workout nothing else can be started', (tester) async {
    await pumpHome(tester);
    WorkoutManager().startWorkout();
    WorkoutManager().minimize();
    await tester.pump();
    expect(find.text('Start workout'), findsNothing);
    final started = WorkoutManager().startTime;
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(WorkoutManager().startTime, started);
    expect(WorkoutManager().activeExercises, isEmpty);
    await tester.runAsync(() => WorkoutManager().discardWorkout());
    await teardown(tester);
  });
}
