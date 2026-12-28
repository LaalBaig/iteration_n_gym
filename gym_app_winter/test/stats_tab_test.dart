import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/stats_tab.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/widgets/muscle_volume_heatmap.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

void main() {
  late AppDatabase db;

  // See workout_detail_screen_test.dart for why DB work runs under runAsync.
  Future<void> seed({bool withData = true}) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
    DatabaseService().db = db;
    if (!withData) return;
    final now = DateTime.now();
    await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench Press', category: 'Chest', lastLog: ''));
    await db.addExercise(ExercisesCompanion.insert(
      id: 'run', name: 'Running', category: 'Cardio', lastLog: '', trackingType: const Value('Time Based'),
    ));
    for (final (id, at) in [('w1', now), ('w2', now.subtract(const Duration(days: 40))), ('w3', DateTime(now.year - 2, 3, 1))]) {
      await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: at, endTime: Value(at.add(const Duration(hours: 1)))));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: id, exerciseId: const Value('bench'), exerciseName: 'Bench Press', setNumber: 1, weight: 100, reps: 5,
      ));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: id, exerciseId: const Value('run'), exerciseName: 'Running', setNumber: 1, weight: 0, reps: 0, time: const Value(1800),
      ));
    }
  }

  Future<void> pumpStats(WidgetTester tester, {ThemeData? theme, bool withData = true, double textScale = 1}) async {
    // iPhone SE, the smallest supported screen. ResponsiveHelper scales too,
    // as the app's init() would: heights shrink more than fonts there.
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
        home: const Scaffold(body: StatsTab()),
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
  }

  Future<void> selectPeriod(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip); // the chip row scrolls on narrow screens
    await tester.tap(chip);
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  for (final (dark, textScale) in [(false, 1.0), (true, 1.0), (false, 1.3)]) {
    testWidgets('every period renders without overflow (${dark ? 'dark' : 'light'}, text ×$textScale)', (tester) async {
      await pumpStats(tester, theme: dark ? ThemeData.dark() : ThemeData.light(), textScale: textScale);
      for (final period in ['This week', 'This month', 'This year', 'All time']) {
        await selectPeriod(tester, period);
        expect(tester.takeException(), isNull, reason: period);
        expect(find.text('Summary'), findsOneWidget);
      }
      await teardown(tester);
    });
  }

  testWidgets('the heatmap shows muscles and follows the chosen period (FT-04, FT-23)', (tester) async {
    await pumpStats(tester);
    await tester.runAsync(() async {
      await db.syncCatalogMuscles({'Bench Press': ['Chest', 'Triceps']});
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    MuscleVolumeHeatmap heatmap() => tester.widget(find.byType(MuscleVolumeHeatmap, skipOffstage: false));
    double total(String muscle) => heatmap().cells[heatmap().rows.indexOf(muscle)].fold(0, (a, b) => a + b);

    expect(heatmap().rows, ['Chest', 'Triceps', 'Cardio']);
    expect((total('Chest'), total('Triceps'), total('Cardio')), (1, 0.5, 1));
    await selectPeriod(tester, 'All time');
    expect((total('Chest'), total('Triceps'), total('Cardio')), (3, 1.5, 3));
    expect(heatmap().columnLabels, hasLength(3)); // years
    await teardown(tester);
  });

  testWidgets('a run is not ranked as lifting volume', (tester) async {
    await pumpStats(tester);
    await selectPeriod(tester, 'All time');
    expect(find.text('1,500 kg'), findsWidgets); // 3 × 100 kg × 5 bench sets
    expect(find.text('1h 30m'), findsOneWidget); // 3 × 30 min of running, in Timed
    await teardown(tester);
  });

  testWidgets('a first bodyweight reaches the mounted tab; later changes leave history alone', (tester) async {
    await pumpStats(tester);
    await tester.runAsync(() async {
      await db.addExercise(ExercisesCompanion.insert(
        id: 'pu', name: 'Push-Ups', category: 'Chest', lastLog: '', exerciseType: const Value('Bodyweight'),
      ));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: 'w1', exerciseId: const Value('pu'), exerciseName: 'Push-Ups', setNumber: 1, weight: 0, reps: 10,
      ));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    SharedPreferences.setMockInitialValues({});
    Future<void> setWeight(double kg) async {
      await tester.runAsync(() async {
        await Bodyweight.set(kg);
        await Future.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }

    await setWeight(80);
    expect(find.text('1,300 kg'), findsWidgets); // 500 bench + 80 × 10 push-ups this week

    await setWeight(60);
    expect(find.text('1,300 kg'), findsWidgets);
    Bodyweight.kg.value = null;
    await teardown(tester);
  });

  testWidgets('no workouts shows one empty state', (tester) async {
    await pumpStats(tester, withData: false);
    expect(find.text('No stats yet'), findsOneWidget);
    expect(find.text('Summary'), findsNothing);
    await teardown(tester);
  });
}
