import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

ExerciseLog _log(String name, {double weight = 0, int reps = 0, int? time, int id = 1}) => ExerciseLog(
      id: id,
      workoutId: 'w',
      exerciseName: name,
      setNumber: 1,
      weight: weight,
      reps: reps,
      time: time,
    );

WorkoutWithLogs _workout(String id, DateTime start, List<String> exercises, {String? description}) =>
    WorkoutWithLogs(
      workout: Workout(id: id, startTime: start, isStandalone: false, description: description),
      logs: [for (final e in exercises) _log(e, weight: 50, reps: 5)],
    );

void main() {
  group('formatLoggedSet', () {
    test('weighted, bodyweight and timed sets', () {
      expect(formatLoggedSet(_log('Bench', weight: 60, reps: 8)), '60kg x 8');
      expect(formatLoggedSet(_log('Bench', weight: 22.5, reps: 10)), '22.5kg x 10');
      expect(formatLoggedSet(_log('Push Up', reps: 12)), '12 reps');
    });

    test('timed sets read the time column (were shown as "0kg x 0")', () {
      expect(formatLoggedSet(_log('Plank', time: 90)), '01:30');
    });

    test('pre-v11 timed sets that kept seconds in weight', () {
      expect(formatLoggedSet(_log('Plank', weight: 45)), '00:45');
    });
  });

  group('filterHistory', () {
    final now = DateTime(2026, 11, 6, 12);
    final items = [
      _workout('a', DateTime(2026, 11, 5), ['Bench Press', 'Squat']),
      _workout('b', DateTime(2026, 10, 20), ['Deadlift'], description: 'Felt heavy today'),
      _workout('c', DateTime(2026, 2, 1), ['Bench Press']),
      _workout('d', DateTime(2025, 12, 30), ['Pull Up']),
    ];
    List<String> ids(List<WorkoutWithLogs> l) => l.map((w) => w.workout.id).toList();

    test('periods', () {
      expect(ids(filterHistory(items, now: now)), ['a', 'b', 'c', 'd']);
      expect(ids(filterHistory(items, period: HistoryPeriod.week, now: now)), ['a']);
      expect(ids(filterHistory(items, period: HistoryPeriod.month, now: now)), ['a', 'b']);
      expect(ids(filterHistory(items, period: HistoryPeriod.year, now: now)), ['a', 'b', 'c']);
    });

    test('query matches exercise names and description, case-insensitively', () {
      expect(ids(filterHistory(items, query: 'bench', now: now)), ['a', 'c']);
      expect(ids(filterHistory(items, query: 'HEAVY', now: now)), ['b']);
    });

    test('every word must match', () {
      expect(ids(filterHistory(items, query: 'bench squat', now: now)), ['a']);
      expect(ids(filterHistory(items, query: 'bench deadlift', now: now)), isEmpty);
    });

    test('query and period combine', () {
      expect(ids(filterHistory(items, query: 'bench', period: HistoryPeriod.week, now: now)), ['a']);
    });
  });

  group('editing helpers', () {
    test('variantFromLogs guesses the layout for exercises with no row', () {
      expect(variantFromLogs([_log('Plank', time: 30)]), LogSetCardVariant.timed);
      expect(variantFromLogs([_log('Dip', reps: 10)]), LogSetCardVariant.bodyweight);
      expect(variantFromLogs([_log('Row', weight: 40, reps: 10)]), LogSetCardVariant.weighted);
    });

    test('logsToSetMaps converts legacy timed sets to the time key', () {
      final maps = logsToSetMaps([_log('Plank', weight: 45)], LogSetCardVariant.timed);
      expect(maps.single['time'], 45);
      expect(maps.single['weight'], 0);
    });

    test('setHasValues per layout', () {
      expect(setHasValues(LogSetCardVariant.weighted, {'weight': 60, 'reps': 0}), isFalse);
      expect(setHasValues(LogSetCardVariant.weighted, {'weight': 60, 'reps': 5}), isTrue);
      expect(setHasValues(LogSetCardVariant.bodyweight, {'weight': 0, 'reps': 5}), isTrue);
      expect(setHasValues(LogSetCardVariant.timed, {'time': 30}), isTrue);
      expect(setHasValues(LogSetCardVariant.timed, {'time': 0}), isFalse);
    });
  });

  group('database', () {
    late AppDatabase db;
    setUp(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });
    tearDown(() => db.close());

    Future<void> addWorkout(String id, DateTime start, {bool standalone = false}) =>
        db.insertWorkout(WorkoutsCompanion.insert(
          id: id,
          startTime: start,
          endTime: Value(start.add(const Duration(hours: 1))),
          isStandalone: Value(standalone),
        ));

    ExerciseLogsCompanion set(String workoutId, String name, int setNumber, {String? exerciseId, String? notes}) =>
        ExerciseLogsCompanion.insert(
          workoutId: workoutId,
          exerciseId: Value(exerciseId),
          exerciseName: name,
          setNumber: setNumber,
          weight: 60,
          reps: 8,
          notes: Value(notes),
        );

    test('watchWorkoutsWithLogs: newest first, sets in logged order, standalone included', () async {
      await addWorkout('old', DateTime(2026, 1, 1));
      await addWorkout('new', DateTime(2026, 2, 1));
      await addWorkout('solo', DateTime(2026, 3, 1), standalone: true);
      await addWorkout('empty', DateTime(2025, 1, 1));
      await db.insertExerciseLog(set('new', 'Squat', 1));
      await db.insertExerciseLog(set('new', 'Bench', 1));
      await db.insertExerciseLog(set('new', 'Squat', 2));
      await db.insertExerciseLog(set('old', 'Row', 1));

      final items = await db.watchWorkoutsWithLogs().first;
      expect(items.map((i) => i.workout.id), ['solo', 'new', 'old', 'empty']);
      expect(items[1].exerciseNames, ['Squat', 'Bench']);
      expect(items[1].logsByExercise['Squat'], hasLength(2));
      expect(items.last.logs, isEmpty);
    });

    test('updateWorkoutWithLogs replaces times, description and sets together', () async {
      await addWorkout('w', DateTime(2026, 1, 1, 9));
      await db.insertExerciseLog(set('w', 'Bench', 1, exerciseId: 'bench'));
      await db.insertExerciseLog(set('w', 'Bench', 2, exerciseId: 'bench'));
      await db.insertExerciseLog(set('other', 'Bench', 1, exerciseId: 'bench'));

      await db.updateWorkoutWithLogs(
        workoutId: 'w',
        startTime: DateTime(2026, 1, 1, 10),
        endTime: DateTime(2026, 1, 1, 11),
        description: 'edited',
        logs: [set('w', 'Bench', 1, exerciseId: 'bench', notes: 'kept note')],
      );

      final item = (await db.watchWorkoutWithLogs('w').first)!;
      expect(item.workout.startTime, DateTime(2026, 1, 1, 10));
      expect(item.workout.description, 'edited');
      expect(item.logs.single.notes, 'kept note');
      expect(item.logs.single.exerciseId, 'bench');
      // Other workouts' sets are untouched.
      expect(await db.getLogsForWorkout('other'), hasLength(1));
    });

    group('last-logged dates', () {
      Future<String> lastLogOf(String id) async =>
          (await (db.select(db.exercises)..where((t) => t.id.equals(id))).getSingle()).lastLog;

      setUp(() async {
        await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench', category: 'Chest', lastLog: 'stale'));
        await db.addExercise(ExercisesCompanion.insert(id: 'squat', name: 'Squat', category: 'Legs', lastLog: 'stale'));
        await addWorkout('w1', DateTime(2026, 11, 1, 18)); // ends 19:00
        await addWorkout('w2', DateTime(2026, 11, 3, 18)); // ends 19:00
        await db.insertExerciseLog(set('w1', 'Bench', 1, exerciseId: 'bench'));
        await db.insertExerciseLog(set('w2', 'Bench', 1, exerciseId: 'bench'));
        await db.insertExerciseLog(set('w1', 'Squat', 1, exerciseId: 'squat'));
      });

      test('refresh uses each exercise\'s latest remaining workout', () async {
        await db.refreshLastLogs();
        expect(await lastLogOf('bench'), AppDatabase.formatLastLog(DateTime(2026, 11, 3, 19)));
        expect(await lastLogOf('squat'), AppDatabase.formatLastLog(DateTime(2026, 11, 1, 19)));
      });

      test('deleting the latest workout falls back to the previous one', () async {
        await db.deleteWorkout('w2');
        expect(await lastLogOf('bench'), AppDatabase.formatLastLog(DateTime(2026, 11, 1, 19)));
      });

      test('deleting every workout clears the dates', () async {
        await db.deleteWorkout('w1');
        await db.deleteWorkout('w2');
        expect(await lastLogOf('bench'), '');
        expect(await lastLogOf('squat'), '');
      });

      test('undo restores the date', () async {
        final workout = (await db.getWorkoutById('w2'))!;
        final logs = await db.getLogsForWorkout('w2');
        await db.deleteWorkout('w2');
        await db.restoreWorkout(workout, logs);
        expect(await lastLogOf('bench'), AppDatabase.formatLastLog(DateTime(2026, 11, 3, 19)));
      });

      test('editing a workout\'s time moves the date', () async {
        await db.updateWorkoutWithLogs(
          workoutId: 'w2',
          startTime: DateTime(2026, 11, 4, 7),
          endTime: DateTime(2026, 11, 4, 8),
          description: null,
          logs: [set('w2', 'Bench', 1, exerciseId: 'bench')],
        );
        expect(await lastLogOf('bench'), AppDatabase.formatLastLog(DateTime(2026, 11, 4, 8)));
      });

      test('clear all history clears the dates', () async {
        await db.clearAllHistory();
        expect(await lastLogOf('bench'), '');
      });
    });
  });

  group('exercise notes', () {
    ExerciseLogWithWorkout entry(String workoutId, DateTime start, int set, String? note) => ExerciseLogWithWorkout(
          log: ExerciseLog(
            id: set, workoutId: workoutId, exerciseName: 'Bench', setNumber: set, weight: 60, reps: 5, notes: note,
          ),
          workout: Workout(id: workoutId, startTime: start, isStandalone: false),
        );

    test('one note per workout, newest first, blanks skipped', () {
      final notes = exerciseNotes([
        entry('w3', DateTime(2026, 11, 5), 1, '  Wide grip '),
        entry('w3', DateTime(2026, 11, 5), 2, 'Wide grip'),
        entry('w2', DateTime(2026, 11, 3), 1, '   '),
        entry('w1', DateTime(2026, 11, 1), 1, 'Shoulder twinge'),
      ]);
      expect(notes.map((n) => (n.workoutId, n.text)), [('w3', 'Wide grip'), ('w1', 'Shoulder twinge')]);
    });

    test('latestNoteForExercise picks the newest workout, not the newest row', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench', category: 'Chest', lastLog: ''));
      expect(await db.latestNoteForExercise('Bench'), isNull);
      // Inserted out of order: an edited workout moved later in time.
      for (final (id, start, note) in [
        ('late', DateTime(2026, 11, 5), 'Paused reps'),
        ('early', DateTime(2026, 11, 1), 'Old note'),
        ('blank', DateTime(2026, 11, 6), '  '),
      ]) {
        await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: start));
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: id, exerciseId: const Value('bench'), exerciseName: 'Bench', setNumber: 1, weight: 60, reps: 5,
          notes: Value(note),
        ));
      }
      expect(await db.latestNoteForExercise('Bench'), 'Paused reps');
    });
  });
}
