import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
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
    ExerciseLogsCompanion? past,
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
      if (past != null) {
        await db.insertWorkout(WorkoutsCompanion.insert(id: 'old', startTime: DateTime(2026, 1, 1)));
        await db.insertExerciseLog(past);
      }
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

  ExerciseLogsCompanion pastSet(String name, {double weight = 0, int reps = 0, int? time}) =>
      ExerciseLogsCompanion.insert(
        workoutId: 'old', exerciseName: name, setNumber: 1, weight: weight, reps: reps, time: Value(time),
      );

  final star = find.byIcon(Icons.star_rounded);
  final runningTime = find.textContaining(RegExp(r'^\d+:\d\d of '), findRichText: true);

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // A draft save may have started on the fake clock (pumping past its 300 ms
    // debounce). Its file I/O needs real time, its callbacks need pumps; drain
    // both, or load() below waits on it forever.
    var drained = false;
    WorkoutDraftStore().load().whenComplete(() => drained = true);
    for (var i = 0; i < 500 && !drained; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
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

  testWidgets('routine values are greyed out and get no record star until ticked', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet(), routineSet()],
        past: pastSet('Bench Press', weight: 50, reps: 8));
    final p = tester.element(find.byType(LogSetCard)).palette;
    Color? last() => tester.widget<TextField>(find.byType(TextField).last).style!.color;

    expect(inputColor(tester), p.text); // the next set to do stands out
    expect(last(), p.secondary);
    expect(star, findsNothing);
    expect(manager.completedSetsCount, 0);

    await tester.tap(find.byIcon(Icons.check_rounded).last);
    await tester.pump();
    expect(last(), p.gold); // celebrated for a moment
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(last(), p.text);
    expect(star, findsOneWidget);
    expect(manager.completedSetsCount, 1);
    await teardown(tester);
  });

  testWidgets('the first time an exercise is logged is no record', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 60, 'reps': 8, 'isCompleted': 1},
    ]);
    expect(star, findsNothing);
    await teardown(tester);
  });

  testWidgets('a new record is celebrated, once per exercise', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {...routineSet(), 'weight': 52.5},
      {...routineSet(), 'weight': 55},
    ], past: pastSet('Bench Press', weight: 50, reps: 8));

    await tester.tap(find.byIcon(Icons.check_rounded).first);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('New record: 52.5 kg × 8'), findsOneWidget);
    expect(find.text('Your heaviest yet, 2.5 kg more'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // it has slid in; now its time runs
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('New record'), findsNothing);
    expect(star, findsOneWidget); // the small star stays

    await tester.tap(find.byIcon(Icons.check_rounded).last);
    await tester.pump(const Duration(seconds: 1));
    expect(star, findsNWidgets(2));
    expect(find.textContaining('New record'), findsNothing);
    await teardown(tester);
  });

  testWidgets('a set without numbers cannot be ticked', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 0, 'reps': 0, 'isCompleted': 0},
    ]);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pump();
    expect(find.text('Enter the weight and reps for set 1 first'), findsOneWidget);
    expect(manager.getLogsForExercise('Bench Press')!.single['isCompleted'], 0);
    await teardown(tester);
  });

  testWidgets('a swipe shows Remove, and Undo brings the set back in its place', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      for (final w in [60, 70, 80]) {'weight': w, 'reps': 8, 'isCompleted': 1},
    ]);
    List<dynamic> weights() => [for (final s in manager.getLogsForExercise('Bench Press')!) s['weight']];

    await tester.drag(find.text('70'), const Offset(-120, 0), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(weights(), [60, 70, 80]); // the swipe alone removes nothing
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(weights(), [60, 80]);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(weights(), [60, 70, 80]);
    expect(find.text('70'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a tap on the number shows Remove; the only set has none', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet(), routineSet()]);
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsNothing);
    await teardown(tester);
  });

  testWidgets('the minus removes the last set, but never a ticked one', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 60, 'reps': 8, 'isCompleted': 1},
      {'weight': 60, 'reps': 8, 'isCompleted': 1},
      routineSet(),
    ]);
    int count() => manager.getLogsForExercise('Bench Press')!.length;
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(count(), 2);
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(count(), 2);
    await teardown(tester);
  });

  testWidgets('a note is written in its sheet', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet()]);
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Wide grip');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.text('Wide grip'), findsOneWidget);
    expect(manager.getNoteForExercise('Bench Press'), 'Wide grip');
    await teardown(tester);
  });

  testWidgets('a long exercise name wraps instead of being cut off', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    const name = 'Single Arm Half Kneeling Cable Lateral Raise Hold';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: LogSetCard(
            exerciseName: name,
            headerTitle: name,
            showLogButton: false,
            showCheckmark: false,
            initialSets: const [{'weight': 0, 'reps': 0}],
            onChanged: (_) {},
            onRemove: () {},
            onAddSet: () {},
            onFinish: (_) {},
          ),
        ),
      ),
    ));
    final title = tester.renderObject<RenderParagraph>(find.text(name));
    expect(title.didExceedMaxLines, isFalse);
    expect(title.overflow, isNot(TextOverflow.ellipsis));
    expect(title.size.height, greaterThan(40)); // more than one line
    expect(tester.takeException(), isNull);
  });

  testWidgets('the card follows the notification; a skip is shown and undone by a tick', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [routineSet(), routineSet()]);
    manager.perform(WorkoutAction.done, 'Bench Press', 0);
    manager.perform(WorkoutAction.skip, 'Bench Press', 1);
    await tester.pump();
    expect(find.text('Skipped'), findsOneWidget);
    expect(manager.completedSetsCount, 1);

    // The card writes its own rows back: both changes must be in them.
    await tester.tap(find.byIcon(Icons.check_rounded).last);
    await tester.pump();
    expect(find.text('Skipped'), findsNothing);
    expect(manager.getLogsForExercise('Bench Press')!.map((s) => s['isCompleted']), [1, 1]);
    expect(manager.completedSetsCount, 2);
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('a timed set started and stopped from the notification runs on the card', (tester) async {
    await pumpCard(tester, 'Plank', LogSetCardVariant.timed, [
      {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 60},
    ], trackingType: 'Time based');
    expect(runningTime, findsNothing);
    manager.perform(WorkoutAction.start, 'Plank', 0);
    await tester.pump();
    expect(runningTime, findsOneWidget);
    manager.perform(WorkoutAction.stop, 'Plank', 0);
    await tester.pump();
    expect(runningTime, findsNothing);
    await teardown(tester);
  });

  testWidgets('ticking a set starts the rest timer (FT-18)', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 60, 'reps': 8, 'isCompleted': 0},
    ]);
    expect(RestTimerNotifier().isRunning, isFalse);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pump();
    expect(RestTimerNotifier().isRunning, isTrue);
    await teardown(tester);
  });

  testWidgets('repeating a set in the same workout is not a second PR', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 60, 'reps': 8, 'isCompleted': 1},
      {'weight': 60, 'reps': 8, 'isCompleted': 1},
      {'weight': 50, 'reps': 7, 'isCompleted': 1},
    ], past: pastSet('Bench Press', weight: 55, reps: 8));
    expect(star, findsOneWidget);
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

  testWidgets('a fractional weight can be typed, copied and saved', (tester) async {
    await pumpCard(tester, 'Bench Press', LogSetCardVariant.weighted, [
      {'weight': 20, 'reps': 8, 'isCompleted': 0},
    ]);
    List<dynamic> weights() => [for (final s in manager.getLogsForExercise('Bench Press')!) s['weight']];

    await tester.enterText(find.byType(TextField).first, '22.5');
    await tester.pump();
    expect(weights(), [22.5]);
    await tester.enterText(find.byType(TextField).first, '2,5'); // comma keyboards
    await tester.pump();
    expect(weights(), [2.5]);
    await tester.enterText(find.byType(TextField).first, '2.5.1'); // refused
    await tester.pump();
    expect(weights(), [2.5]);

    await tester.tap(find.text('Add set'));
    await tester.pumpAndSettle();
    expect(weights(), [2.5, 2.5]);
    expect(find.text('2.5'), findsOneWidget); // the first field still says "2,5"
    expect(manager.totalVolume, 20); // the copy is a suggestion until it is done
    await tester.tap(find.byIcon(Icons.check_rounded).last);
    await tester.pump();
    expect(manager.totalVolume, 40);

    await tester.runAsync(() => manager.finishWorkout());
    final logs = await tester.runAsync(() => db.getLogsForExercise('Bench Press'));
    expect(logs!.map((l) => l.weight), [2.5, 2.5]);
    await teardown(tester);
  });

  group('target time', () {
    Future<void> pumpPlank(WidgetTester tester, {Map<String, dynamic> extra = const {}, int? pastTime}) => pumpCard(
          tester,
          'Plank',
          LogSetCardVariant.timed,
          [
            {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, ...extra},
          ],
          trackingType: 'Time Based',
          past: pastTime == null ? null : pastSet('Plank', time: pastTime),
        );
    Map<String, dynamic> stored() => manager.getLogsForExercise('Plank')!.first;

    Future<void> enterOneMinute(WidgetTester tester, String button) async {
      await tester.tap(find.text('–').last);
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(const ValueKey('minutes')), const Offset(0, -44)); // one row
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }

    testWidgets('an entered time is a target, not time already done', (tester) async {
      await pumpPlank(tester);
      await enterOneMinute(tester, 'Set target');

      expect(find.text('1:00'), findsOneWidget);
      expect(star, findsNothing);
      expect(stored()['targetTime'], 60);
      expect(stored()['time'], 0);
      expect(manager.completedSetsCount, 0);

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump(const Duration(milliseconds: 50));
      expect(runningTime, findsOneWidget);
      expect(stored()['runningSinceMs'], isNotNull);
      await teardown(tester);
    });

    testWidgets('"Log as done" records the time without the timer', (tester) async {
      await pumpPlank(tester);
      await enterOneMinute(tester, 'Log as done');
      expect(stored()['time'], 60);
      expect(manager.completedSetsCount, 1);
      await teardown(tester);
    });

    testWidgets('no PR badge while running; it shows when the target is reached', (tester) async {
      await pumpPlank(tester, pastTime: 50, extra: {
        'targetTime': 60,
        'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 58000,
      });
      expect(runningTime, findsOneWidget);
      expect(star, findsNothing);

      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 2300)));
      await tester.pump(const Duration(seconds: 3)); // fires timers on the fake clock too
      await tester.pump();

      expect(runningTime, findsNothing);
      expect(find.text('1:00'), findsOneWidget);
      expect(find.text('New record: 1:00'), findsOneWidget);
      expect(stored()['time'], 60);
      await teardown(tester);
    });

    testWidgets('Add set aims for the time of a set done without a target', (tester) async {
      await pumpPlank(tester, extra: {'time': 45, 'isCompleted': 1});
      await tester.tap(find.text('Add set'));
      await tester.pumpAndSettle();
      final added = manager.getLogsForExercise('Plank')!.last;
      expect(added['targetTime'], 45);
      expect(added['time'], 0);
      expect(manager.completedSetsCount, 1); // the new set isn't done yet
      await teardown(tester);
    });

    testWidgets('Add set keeps the target', (tester) async {
      await pumpPlank(tester, extra: {'targetTime': 45});
      await tester.tap(find.text('Add set'));
      await tester.pumpAndSettle();
      expect(find.text('0:45'), findsNWidgets(2));
      expect(manager.getLogsForExercise('Plank')!.last['targetTime'], 45);
      await teardown(tester);
    });
  });

  testWidgets('stopSetTimers also stops the timer on the visible card', (tester) async {
    await pumpCard(
      tester,
      'Plank',
      LogSetCardVariant.timed,
      [
        {
          'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 300,
          'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 45000,
        },
      ],
      trackingType: 'Time Based',
    );
    expect(runningTime, findsOneWidget);

    manager.stopSetTimers();
    await tester.pump();

    expect(runningTime, findsNothing);
    expect(find.text('0:45'), findsOneWidget);
    expect(manager.completedSetsCount, 1);
    await teardown(tester);
  });
}
