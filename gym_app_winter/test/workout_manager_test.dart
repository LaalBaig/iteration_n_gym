import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // startWorkout() persists via SharedPreferences, which needs the test
  // binding for its platform channel and an in-memory store to back it.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WorkoutManager State Tracking Tests', () {
    late WorkoutManager manager;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      manager = WorkoutManager();
      // Ensure it is in a clean state
      if (manager.isActive) {
        // We can't easily await discardWorkout in sync setUp if it calls DB, 
        // but startWorkout is sync and clears state.
        manager.startWorkout();
      }
    });

    test('startWorkout clears all tracking lists', () {
      manager.trackNewlyCreatedExercise('ex_1');
      manager.trackRestoredExercise('ex_2');
      expect(manager.newlyCreatedExerciseIds, contains('ex_1'));
      expect(manager.restoredExerciseIds, contains('ex_2'));

      manager.startWorkout();

      expect(manager.newlyCreatedExerciseIds, isEmpty);
      expect(manager.restoredExerciseIds, isEmpty);
      expect(manager.isActive, isTrue);
    });

    test('trackNewlyCreatedExercise adds unique IDs only', () {
      manager.startWorkout();
      manager.trackNewlyCreatedExercise('ex_1');
      manager.trackNewlyCreatedExercise('ex_1');
      manager.trackNewlyCreatedExercise('ex_2');

      expect(manager.newlyCreatedExerciseIds, hasLength(2));
      expect(manager.newlyCreatedExerciseIds, containsAll(['ex_1', 'ex_2']));
    });

    test('trackRestoredExercise adds unique IDs only', () {
      manager.startWorkout();
      manager.trackRestoredExercise('ex_1');
      manager.trackRestoredExercise('ex_1');
      manager.trackRestoredExercise('ex_2');

      expect(manager.restoredExerciseIds, hasLength(2));
      expect(manager.restoredExerciseIds, containsAll(['ex_1', 'ex_2']));
    });
  });

  group('WorkoutManager draft persistence', () {
    final manager = WorkoutManager();
    late Directory dir;

    final bench = Exercise(
      id: 'ex_bench_press',
      name: 'Bench Press',
      lastLog: '',
      category: 'Chest',
      exerciseType: 'Weighted',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dir = await Directory.systemTemp.createTemp('wm_draft_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      if (manager.isActive) await manager.discardWorkout();
    });

    tearDown(() async {
      if (manager.isActive) await manager.discardWorkout();
      await WorkoutDraftStore().load(); // drain queued writes
      await dir.delete(recursive: true);
    });

    void logBenchSession() {
      manager.startWorkout();
      manager.addExercise(bench);
      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 1},
        {'weight': 0, 'reps': 0, 'isCompleted': 0},
      ]);
      manager.setNoteForExercise('Bench Press', 'felt strong');
      manager.trackNewlyCreatedExercise('custom_1');
    }

    test('a draft written mid-session restores the full session', () async {
      logBenchSession();
      final startTime = manager.startTime;
      await manager.flushDraft();

      // Simulate the app being killed: in-memory state is gone, file remains.
      final draft = await WorkoutDraftStore().load();
      expect(draft, isNotNull);
      await manager.discardWorkout();
      await WorkoutDraftStore().save(draft!);

      expect(await manager.restoreDraft(), isTrue);
      expect(manager.isActive, isTrue);
      expect(manager.isMinimized, isTrue);
      expect(manager.startTime!.millisecondsSinceEpoch,
          startTime!.millisecondsSinceEpoch);
      expect(manager.activeExercises.single.name, 'Bench Press');
      expect(manager.activeExercises.single.exerciseType, 'Weighted');
      expect(manager.getLogsForExercise('Bench Press'), hasLength(2));
      expect(manager.completedSetsCount, 1);
      expect(manager.getNoteForExercise('Bench Press'), 'felt strong');
      expect(manager.newlyCreatedExerciseIds, ['custom_1']);
    });

    test('changes are saved without an explicit flush', () async {
      logBenchSession();
      await Future.delayed(const Duration(milliseconds: 400));
      final draft = await WorkoutDraftStore().load();
      expect(draft?['activeExercises'], hasLength(1));
    });

    test('discarding the workout deletes the draft', () async {
      logBenchSession();
      await manager.flushDraft();
      await manager.discardWorkout();
      expect(await WorkoutDraftStore().load(), isNull);
      expect(await manager.restoreDraft(), isFalse);
    });

    test('pending catalog entries survive a restore', () async {
      logBenchSession();
      manager.registerPendingCatalogEntry(
        'Bench Press',
        const PendingCatalogEntry(
          kind: PendingCatalogKind.recreate,
          exerciseId: 'ex_bench_press',
          muscles: ['Chest', 'Triceps'],
          replacedName: 'Bench Press',
        ),
      );
      await manager.flushDraft();
      final draft = await WorkoutDraftStore().load();
      await manager.discardWorkout();
      await WorkoutDraftStore().save(draft!);

      expect(await manager.restoreDraft(), isTrue);
      final entry = manager.pendingCatalogEntryFor('Bench Press');
      expect(entry?.kind, PendingCatalogKind.recreate);
      expect(entry?.muscles, ['Chest', 'Triceps']);
      expect(entry?.replacedName, 'Bench Press');
    });

    test('removing an exercise drops its pending catalog entry', () {
      logBenchSession();
      manager.registerPendingCatalogEntry(
        'Bench Press',
        const PendingCatalogEntry(kind: PendingCatalogKind.create, exerciseId: 'ex_bench_press'),
      );
      manager.removeExercise('Bench Press');
      expect(manager.pendingCatalogEntryFor('Bench Press'), isNull);
    });

    test('renaming keeps order, sets, a running timer, the note and pending entry', () {
      logBenchSession();
      manager.addExercise(Exercise(id: 'x', name: 'Plank', lastLog: '', category: 'Core', trackingType: 'Time based'));
      final since = DateTime.now().millisecondsSinceEpoch - 5000;
      manager.addLogsForExercise('Plank', [{'time': 0, 'runningSinceMs': since}]);
      manager.registerPendingCatalogEntry(
          'Bench Press', const PendingCatalogEntry(kind: PendingCatalogKind.create, exerciseId: 'b'));

      manager.renameExercise('Bench Press', 'Paused Bench', category: 'Triceps');
      manager.renameExercise('Plank', 'Long Plank', category: 'Core');
      manager.renameExercise('Not here', 'Whatever', category: 'Core');

      expect(manager.activeExercises.map((e) => e.name), ['Paused Bench', 'Long Plank']);
      expect(manager.activeExercises.first.id, bench.id);
      expect(manager.activeExercises.first.category, 'Triceps');
      expect((manager.toDraftJson()['workoutLogs'] as Map).keys, ['Paused Bench', 'Long Plank']);
      expect(manager.getNoteForExercise('Paused Bench'), 'felt strong');
      expect(manager.pendingCatalogEntryFor('Paused Bench')?.exerciseId, 'b');
      expect(manager.currentExerciseName, 'Long Plank');
      manager.stopSetTimers();
      expect(manager.getLogsForExercise('Long Plank')!.single['time'], greaterThanOrEqualTo(5));
    });

    test('a draft from an unknown version is ignored and removed', () async {
      await WorkoutDraftStore().save({'version': 999, 'startTime': 0});
      expect(await manager.restoreDraft(), isFalse);
      expect(manager.isActive, isFalse);
      expect(await WorkoutDraftStore().load(), isNull);
    });
  });

  group('WorkoutManager set completion and duration', () {
    final manager = WorkoutManager();
    late Directory dir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dir = await Directory.systemTemp.createTemp('wm_sets_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      if (manager.isActive) await manager.discardWorkout();
      manager.startWorkout();
      manager.addExercise(Exercise(
        id: 'ex_bench_press',
        name: 'Bench Press',
        lastLog: '',
        category: 'Chest',
        exerciseType: 'Weighted',
      ));
      manager.addExercise(Exercise(
        id: 'ex_push_up',
        name: 'Push Up',
        lastLog: '',
        category: 'Chest',
        exerciseType: 'Bodyweight',
      ));
    });

    tearDown(() async {
      if (manager.isActive) await manager.discardWorkout();
      await WorkoutDraftStore().load();
      await dir.delete(recursive: true);
    });

    test('filled sets count whether ticked or not; empty ones never do', () {
      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 1}, // ticked
        {'weight': 60, 'reps': 8, 'isCompleted': 0}, // filled, not ticked
        {'weight': 0, 'reps': 0, 'isCompleted': 1}, // ticked then cleared
      ]);
      manager.addLogsForExercise('Push Up', [
        {'weight': 0, 'reps': 12, 'isCompleted': 1},
        {'weight': 0, 'reps': 10, 'isCompleted': 0},
      ]);

      expect(manager.completedSetsCount, 4);
      expect(manager.completedExerciseNames, ['Bench Press', 'Push Up']);
    });

    test('an exercise with only unticked filled sets is still completed', () {
      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 0},
      ]);
      expect(manager.completedExerciseNames, ['Bench Press']);
    });

    test('an exercise with only empty sets is not completed', () {
      manager.addLogsForExercise('Bench Press', [
        {'weight': 0, 'reps': 0, 'isCompleted': 1},
      ]);
      expect(manager.completedExerciseNames, isEmpty);
    });

    test('untouched routine values count only once ticked', () {
      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 0, 'isPrefilled': 1},
      ]);
      expect(manager.completedSetsCount, 0);
      expect(manager.completedExerciseNames, isEmpty);
      expect(manager.totalVolume, 0);

      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 1, 'isPrefilled': 1},
      ]);
      expect(manager.completedSetsCount, 1);
    });

    test('stopSetTimers stores the time a running set reached', () {
      manager.addExercise(Exercise(
        id: 'ex_plank', name: 'Plank', lastLog: '', category: 'Core', trackingType: 'Time Based',
      ));
      manager.addLogsForExercise('Plank', [
        {
          'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0,
          'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 45000,
        },
      ]);
      expect(manager.completedSetsCount, 0);

      manager.stopSetTimers();

      final set = manager.getLogsForExercise('Plank')!.single;
      expect(set['time'], inInclusiveRange(45, 46));
      expect(set['isCompleted'], 1);
      expect(set.containsKey('runningSinceMs'), isFalse);
      expect(manager.completedSetsCount, 1);
    });

    group('target time', () {
      Map<String, dynamic> running({required int startedAgoMs, int? target}) => {
            'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0,
            'targetTime': ?target,
            'runningSinceMs': DateTime.now().millisecondsSinceEpoch - startedAgoMs,
          };
      Map<String, dynamic> plank() => manager.getLogsForExercise('Plank')!.first;

      setUp(() => manager.addExercise(Exercise(
            id: 'ex_plank', name: 'Plank', lastLog: '', category: 'Core', trackingType: 'Time Based',
          )));

      test('a set runs for the real time, then stops at its target and starts the rest', () async {
        manager.addLogsForExercise('Plank', [running(startedAgoMs: 58500, target: 60)]);
        await Future.delayed(const Duration(milliseconds: 700));
        expect(plank()['runningSinceMs'], isNotNull); // 59.2 s: not yet
        expect(manager.completedSetsCount, 0);

        await Future.delayed(const Duration(milliseconds: 1100));
        expect(plank()['time'], 60);
        expect(plank()['isCompleted'], 1);
        expect(plank().containsKey('runningSinceMs'), isFalse);
        expect(manager.completedSetsCount, 1);
        expect(RestTimerNotifier().isRunning, isTrue);
      });

      test('found late (screen was off): time is the target, rest counts from then', () async {
        manager.addLogsForExercise('Plank', [running(startedAgoMs: 90000, target: 60)]);
        await Future.delayed(const Duration(milliseconds: 50));
        expect(plank()['time'], 60);
        expect(RestTimerNotifier().remainingTime, inInclusiveRange(58, 60));
      });

      test('found after the rest would be over: no rest timer', () async {
        manager.addLogsForExercise('Plank', [running(startedAgoMs: 600000, target: 60)]);
        await Future.delayed(const Duration(milliseconds: 50));
        expect(plank()['time'], 60);
        expect(RestTimerNotifier().isRunning, isFalse);
      });

      test('without a target it keeps counting', () async {
        manager.addLogsForExercise('Plank', [running(startedAgoMs: 90000)]);
        await Future.delayed(const Duration(milliseconds: 50));
        expect(plank()['runningSinceMs'], isNotNull);
        manager.stopSetTimers();
        expect(plank()['time'], 90);
      });

      test('a target alone is not a logged set', () {
        manager.addLogsForExercise('Plank', [
          {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 60},
        ]);
        expect(manager.completedSetsCount, 0);
      });
    });

    test('ending a workout cancels the rest timer', () async {
      RestTimerNotifier().start();
      await manager.discardWorkout();
      expect(RestTimerNotifier().isRunning, isFalse);
    });

    test('setStartTime moves the start and clamps future times to now', () {
      final earlier = DateTime.now().subtract(const Duration(minutes: 30));
      manager.setStartTime(earlier);
      expect(manager.elapsedSeconds, inInclusiveRange(1799, 1801));
      expect(manager.formattedDuration, startsWith('30:0'));

      manager.setStartTime(DateTime.now().add(const Duration(hours: 1)));
      expect(manager.elapsedSeconds, 0);
    });

    test('an exercise moves to the place the list gives', () {
      for (final name in ['A', 'B', 'C']) {
        manager.addExercise(Exercise(id: name, name: name, lastLog: '', category: 'Chest'));
      }
      List<String> order() => [for (final e in manager.activeExercises) e.name];
      final before = order();
      final a = before.indexOf('A');
      manager.reorderExercises(a, a + 1); // one down
      expect(order().sublist(a), ['B', 'A', 'C']);
      manager.reorderExercises(a + 1, a);
      expect(order(), before);
    });

    test('a removed exercise comes back with its place, sets and note', () {
      for (final name in ['A', 'B', 'C']) {
        manager.addExercise(Exercise(id: name, name: name, lastLog: '', category: 'Chest'));
      }
      manager.addLogsForExercise('B', [{'weight': 60, 'reps': 8, 'isCompleted': 1}]);
      manager.setNoteForExercise('B', 'Wide grip');
      final before = manager.activeExercises.map((e) => e.name).toList();

      final undo = manager.removeExercise('B');
      expect(manager.activeExercises.map((e) => e.name), isNot(contains('B')));
      expect(manager.completedSetsCount, 0);

      undo();
      undo(); // a second press changes nothing
      expect(manager.activeExercises.map((e) => e.name), before);
      expect(manager.completedSetsCount, 1);
      expect(manager.getNoteForExercise('B'), 'Wide grip');
    });

    test('durations over an hour are shown with hours', () {
      manager.setStartTime(DateTime.now().subtract(const Duration(hours: 1, minutes: 5)));
      expect(manager.formattedDuration, startsWith('1:05:0'));
    });
  });
}
