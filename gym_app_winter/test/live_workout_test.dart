import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/live_workout.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backlog FT-11 to FT-14: what the live notification shows, and its buttons.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manager = WorkoutManager();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AppDatabase db;
  late Directory dir;

  Map<String, dynamic> planned(num weight, int reps) =>
      {'weight': weight, 'reps': reps, 'isCompleted': 0, 'isPrefilled': 1};

  void add(String name, List<Map<String, dynamic>>? sets, {String category = 'Chest', String? type, String? tracking}) {
    manager.addExercise(Exercise(
      id: name, name: name, lastLog: '', category: category, exerciseType: type, trackingType: tracking,
    ));
    if (sets != null) manager.addLogsForExercise(name, sets);
  }

  (String, int)? at() {
    final step = manager.currentStep;
    return step == null ? null : (step.exercise.name, step.index);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = await Directory.systemTemp.createTemp('live_workout_test');
    WorkoutDraftStore.directoryProvider = () async => dir;
    db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    DatabaseService().db = db;
    manager.startWorkout();
  });

  tearDown(() async {
    LiveWorkout().detach();
    messenger.setMockMethodCallHandler(LiveWorkout.channel, null);
    if (manager.isActive) await manager.discardWorkout();
    await WorkoutDraftStore().load();
    await db.close();
    await dir.delete(recursive: true);
  });

  test('a whole workout can be ticked off; a skipped set is not saved', () async {
    add('Bench', [planned(60, 8), planned(62.5, 6)]);
    add('Push Up', [planned(0, 12)], type: 'Bodyweight');

    expect(LiveWorkout.content(), containsPair('detail', 'Set 1 of 2 · 60 kg × 8'));
    expect(manager.perform(WorkoutAction.done, 'Bench', 0), isTrue);
    expect(RestTimerNotifier().isRunning, isTrue);
    expect(at(), ('Bench', 1));
    // A double tap must not tick the next set.
    expect(manager.perform(WorkoutAction.done, 'Bench', 0), isFalse);
    expect(at(), ('Bench', 1));

    expect(manager.perform(WorkoutAction.skip, 'Bench', 1), isTrue);
    expect(at(), ('Push Up', 0));
    expect(LiveWorkout.content(), containsPair('detail', 'Set 1 of 1 · 12 reps'));
    expect(manager.perform(WorkoutAction.done, 'Push Up', 0), isTrue);
    expect(at(), isNull);
    expect(LiveWorkout.content(), containsPair('title', 'All sets done'));
    expect(manager.completedSetsCount, 2);

    await manager.finishWorkout();
    final logs = await db.select(db.exerciseLogs).get();
    expect(logs.map((l) => (l.exerciseName, l.weight, l.reps)), [('Bench', 60, 8), ('Push Up', 0, 12)]);
    expect(LiveWorkout.content(), isNull);
  });

  test('a set the user typed in themselves is not saved once skipped', () {
    add('Bench', [{'weight': 60, 'reps': 8, 'isCompleted': 0}]);
    expect(manager.completedSetsCount, 1);
    manager.perform(WorkoutAction.skip, 'Bench', 0);
    expect(manager.completedSetsCount, 0);
    expect(manager.totalVolume, 0);
  });

  test('a set without values can be skipped but not ticked, also before its card existed', () {
    add('Bench', null);
    expect(manager.currentStep!.actions, [WorkoutAction.skip]);
    expect(LiveWorkout.content()!['detail'], contains('enter weight and reps'));
    expect(manager.perform(WorkoutAction.done, 'Bench', 0), isFalse);
    expect(manager.perform(WorkoutAction.skip, 'Bench', 0), isTrue);
    expect(at(), isNull);
  });

  test('goes on from the exercise last worked on, then wraps round', () {
    add('A', [planned(10, 5)]);
    add('B', [planned(10, 5), planned(10, 5)]);
    add('C', [planned(10, 5)]);
    // Ticked on the card, out of order.
    manager.addLogsForExercise('B', [{...planned(10, 5), 'isCompleted': 1}, planned(10, 5)]);
    expect(at(), ('B', 1));
    manager.perform(WorkoutAction.done, 'B', 1);
    expect(at(), ('C', 0));
    manager.perform(WorkoutAction.done, 'C', 0);
    expect(at(), ('A', 0));
  });

  test('a timed set runs, fills towards its target, and stops', () async {
    add('Plank', [
      {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 60},
      {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0},
    ], tracking: 'Time based');
    expect(LiveWorkout.content()!['detail'], 'Set 1 of 2 · 1:00');
    expect(LiveWorkout.content()!['actions'], ['start', 'skip']);

    manager.perform(WorkoutAction.start, 'Plank', 0);
    var content = LiveWorkout.content()!;
    expect(content['actions'], ['stop']);
    expect(content['timer'], 'set');
    expect((content['timerEndMs'] as int) - (content['timerStartMs'] as int), 60000);

    // As if 10 s had passed.
    final sets = manager.getLogsForExercise('Plank')!;
    manager.addLogsForExercise('Plank', [
      {...sets[0], 'runningSinceMs': (sets[0]['runningSinceMs'] as int) - 10000},
      sets[1],
    ]);
    manager.perform(WorkoutAction.stop, 'Plank', 0);
    expect(manager.getLogsForExercise('Plank')![0], containsPair('time', 10));
    content = LiveWorkout.content()!;
    expect(at(), ('Plank', 1));
    expect(content['timer'], 'rest');
    expect((content['timerEndMs'] as int) - (content['timerStartMs'] as int), 90000);

    // No target: counts up, so there is no end to fill towards.
    manager.perform(WorkoutAction.start, 'Plank', 1);
    expect(LiveWorkout.content(), allOf(containsPair('timer', 'set'), containsPair('timerEndMs', null)));
  });

  test('a press after the target passed in a suspended app stores the target time', () {
    add('Plank', [
      {
        'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 30,
        'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 50000,
      },
      {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 30},
    ], tracking: 'Time based');
    manager.perform(WorkoutAction.stop, 'Plank', 0);
    expect(manager.getLogsForExercise('Plank')![0], allOf(containsPair('time', 30), containsPair('isCompleted', 1)));
    expect(at(), ('Plank', 1));
    // Rest began at the target, 20 s ago.
    expect(RestTimerNotifier().remainingTime, inInclusiveRange(68, 70));
  });

  test('a restored draft keeps skipped sets and the place in the workout', () async {
    add('A', [planned(10, 5)]);
    add('B', [planned(10, 5), planned(10, 5), planned(10, 5)]);
    manager.addLogsForExercise('B', [{...planned(10, 5), 'isCompleted': 1}, planned(10, 5), planned(10, 5)]);
    manager.perform(WorkoutAction.skip, 'B', 1);
    await manager.flushDraft();
    final draft = (await WorkoutDraftStore().load())!;
    await manager.discardWorkout();
    expect(manager.restoreFromDraft(draft), isTrue);
    expect(at(), ('B', 2));
  });

  group('bridge', () {
    final calls = <MethodCall>[];
    List<Object?> waiting = const [];

    setUp(() {
      calls.clear();
      waiting = const [];
      messenger.setMockMethodCallHandler(LiveWorkout.channel, (call) async {
        calls.add(call);
        return call.method == 'ready' ? waiting : null;
      });
    });

    Future<void> press(String action, String exercise, int index) => messenger.handlePlatformMessage(
          LiveWorkout.channel.name,
          LiveWorkout.channel.codec.encodeMethodCall(
              MethodCall('action', {'action': action, 'exercise': exercise, 'index': index})),
          (_) {},
        );

    test('a press is stored and shown before the answer', () async {
      add('Bench', [planned(60, 8), planned(60, 8)]);
      await LiveWorkout().attach();
      expect(calls.map((c) => c.method), ['ready', 'update']);

      await press('done', 'Bench', 0);
      expect((calls.last.arguments as Map)['index'], 1);
      final draft = (await WorkoutDraftStore().load())!;
      expect(((draft['workoutLogs'] as Map)['Bench'] as List).first['isCompleted'], 1);
    });

    test('presses made while the app was closed are applied at the start', () async {
      add('Bench', [planned(60, 8), planned(60, 8)]);
      waiting = [
        {'action': 'done', 'exercise': 'Bench', 'index': 0},
      ];
      await LiveWorkout().attach();
      expect(at(), ('Bench', 1));
    });

    test('ticking clocks send nothing; the end of the workout ends it', () async {
      add('Bench', [planned(60, 8)]);
      await LiveWorkout().attach();
      calls.clear();
      manager.notifyListeners();
      await Future.delayed(const Duration(milliseconds: 250));
      expect(calls, isEmpty);
      await manager.discardWorkout();
      await Future.delayed(const Duration(milliseconds: 250));
      expect(calls.map((c) => c.method), ['end']);
    });

    test('without a workout, a leftover notification is ended at the start', () async {
      await manager.discardWorkout();
      await LiveWorkout().attach();
      expect(calls.map((c) => c.method), ['ready', 'end']);
    });
  });
}
