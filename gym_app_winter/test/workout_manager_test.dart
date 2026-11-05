import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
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

    test('a draft from an unknown version is ignored and removed', () async {
      await WorkoutDraftStore().save({'version': 999, 'startTime': 0});
      expect(await manager.restoreDraft(), isFalse);
      expect(manager.isActive, isFalse);
      expect(await WorkoutDraftStore().load(), isNull);
    });
  });
}
