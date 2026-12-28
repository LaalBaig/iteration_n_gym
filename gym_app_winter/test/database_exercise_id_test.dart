import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The schema exactly as v12 created it (dumped from the generated code
/// before the v13 change), so the migration runs against a real old DB.
const _v12Schema = [
  'CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "category" TEXT NOT NULL, "last_log" TEXT NOT NULL, "is_deleted" INTEGER NOT NULL DEFAULT 0 CHECK ("is_deleted" IN (0, 1)), "is_tracked" INTEGER NOT NULL DEFAULT 1 CHECK ("is_tracked" IN (0, 1)), "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "workouts" ("id" TEXT NOT NULL, "start_time" INTEGER NOT NULL, "end_time" INTEGER NULL, "is_standalone" INTEGER NOT NULL DEFAULT 0 CHECK ("is_standalone" IN (0, 1)), "description" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "exercise_logs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "workout_id" TEXT NOT NULL, "exercise_name" TEXT NOT NULL, "set_number" INTEGER NOT NULL, "weight" REAL NOT NULL, "reps" INTEGER NOT NULL, "time" INTEGER NULL, "notes" TEXT NULL)',
  'CREATE TABLE "muscle_groups" ("id" TEXT NOT NULL, "name" TEXT NOT NULL UNIQUE, PRIMARY KEY ("id"))',
  'CREATE TABLE "exercise_muscle_groups" ("exercise_id" TEXT NOT NULL, "muscle_group_id" TEXT NOT NULL, "role" INTEGER NOT NULL, PRIMARY KEY ("exercise_id", "muscle_group_id"))',
  'CREATE TABLE "routines" ("id" TEXT NOT NULL, "title" TEXT NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "routine_exercises" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "routine_id" TEXT NOT NULL, "exercise_name" TEXT NOT NULL, "category" TEXT NOT NULL, "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, "exercise_order" INTEGER NOT NULL, "sets" TEXT NULL)',
];

Future<void> _addExercise(AppDatabase db, String id, String name,
    {bool isDeleted = false, bool isTracked = true}) {
  return db.addExercise(ExercisesCompanion.insert(
    id: id,
    name: name,
    category: 'Chest',
    lastLog: '',
    isDeleted: Value(isDeleted),
    isTracked: Value(isTracked),
  ));
}

Future<void> _addLog(AppDatabase db, String workoutId, String name, String? exerciseId) async {
  await db.into(db.workouts).insert(
        WorkoutsCompanion.insert(id: workoutId, startTime: DateTime(2026, 1, 1)),
        mode: InsertMode.insertOrIgnore,
      );
  await db.insertExerciseLog(ExerciseLogsCompanion.insert(
    workoutId: workoutId,
    exerciseId: Value(exerciseId),
    exerciseName: name,
    setNumber: 1,
    weight: 60,
    reps: 8,
  ));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Each test opens its own in-memory database on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('v12 → v13 links existing logs to exercise rows by name', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
      for (final sql in _v12Schema) {
        raw.execute(sql);
      }
      raw.execute('''
        INSERT INTO exercises (id, name, category, last_log, is_deleted, is_tracked) VALUES
          ('bench', 'Bench Press', 'Chest', '', 0, 1),
          ('squat', 'Squat', 'Legs', '', 1, 1),
          ('row_old', 'Row', 'Back', '', 1, 1),
          ('row_new', 'Row', 'Back', '', 0, 1)
      ''');
      raw.execute("INSERT INTO workouts (id, start_time) VALUES ('w1', 0)");
      raw.execute('''
        INSERT INTO exercise_logs (workout_id, exercise_name, set_number, weight, reps) VALUES
          ('w1', 'Bench Press', 1, 60, 8),
          ('w1', 'Squat', 1, 100, 5),
          ('w1', 'Row', 1, 50, 10),
          ('w1', 'Curl (Deleted)', 1, 15, 12)
      ''');
      raw.execute('PRAGMA user_version = 12');
    }));
    addTearDown(db.close);

    final logs = await db.select(db.exerciseLogs).get();
    final idByName = {for (final l in logs) l.exerciseName: l.exerciseId};
    expect(idByName, {
      'Bench Press': 'bench',
      'Squat': 'squat', // only a (recently) deleted row: still linked
      'Row': 'row_new', // the live row wins over the deleted duplicate
      'Curl (Deleted)': null,
    });
    // Nothing else about the logs changed.
    expect(logs.map((l) => l.weight), [60, 100, 50, 15]);

    final index = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_exercise_logs_exercise_id'")
        .get();
    expect(index, hasLength(1));
  });

  // drift writes user_version only after the whole open succeeds, with no
  // transaction on drift_sqflite — so a launch killed mid-upgrade leaves the
  // v13 column in place under version 12. The next launch must still open.
  test('v12 → v13 recovers when a previous upgrade was interrupted', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
      for (final sql in _v12Schema) {
        raw.execute(sql);
      }
      raw.execute('ALTER TABLE exercise_logs ADD COLUMN exercise_id TEXT NULL');
      raw.execute('CREATE INDEX idx_exercise_logs_exercise_id ON exercise_logs (exercise_id)');
      raw.execute('''
        INSERT INTO exercises (id, name, category, last_log, is_deleted, is_tracked) VALUES
          ('bench', 'Bench Press', 'Chest', '', 0, 1),
          ('squat', 'Squat', 'Legs', '', 0, 1)
      ''');
      raw.execute("INSERT INTO workouts (id, start_time) VALUES ('w1', 0)");
      raw.execute('''
        INSERT INTO exercise_logs (workout_id, exercise_name, exercise_id, set_number, weight, reps) VALUES
          ('w1', 'Bench Press', NULL, 1, 60, 8),
          ('w1', 'Squat', 'squat_other', 1, 100, 5)
      ''');
      raw.execute('PRAGMA user_version = 12');
    }));
    addTearDown(db.close);

    final logs = await db.select(db.exerciseLogs).get();
    expect({for (final l in logs) l.exerciseName: l.exerciseId}, {
      'Bench Press': 'bench', // backfilled
      'Squat': 'squat_other', // already linked: left alone
    });
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 14);
  });

  group('id-linked history', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });
    tearDown(() => db.close());

    test('a fresh install creates the exercise_id index', () async {
      final index = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_exercise_logs_exercise_id'")
          .get();
      expect(index, hasLength(1));
    });

    test('permanent delete unlinks + relabels; a recreated exercise starts clean', () async {
      await _addExercise(db, 'bench_1', 'Bench Press');
      await _addLog(db, 'w1', 'Bench Press', 'bench_1');

      await db.deleteExercisePermanently('bench_1', 'Bench Press');
      await _addExercise(db, 'bench_2', 'Bench Press');

      expect(await db.getLogsForExercise('Bench Press'), isEmpty);
      final old = await db.getLogsForExercise('Bench Press (Deleted)');
      expect(old.single.exerciseId, isNull);

      await _addLog(db, 'w2', 'Bench Press', 'bench_2');
      expect((await db.getLogsForExercise('Bench Press')).single.workoutId, 'w2');
    });

    test('history lookups follow the id, not other rows with the same name', () async {
      await _addExercise(db, 'row_old', 'Row', isDeleted: true, isTracked: false);
      await _addExercise(db, 'row_new', 'Row');
      await _addLog(db, 'w1', 'Row', 'row_old');
      await _addLog(db, 'w2', 'Row', 'row_new');

      final history = await db.watchLogsWithWorkoutForExercise('Row').first;
      expect(history.map((h) => h.workout.id), ['w2']);

      final all = await db.watchAllLogsWithWorkoutAndExercise().first;
      expect({for (final l in all) l.log.workoutId: l.exercise.id}, {'w1': 'row_old', 'w2': 'row_new'});
    });

    test('logs with no linked row show as a deleted placeholder exercise', () async {
      await _addLog(db, 'w1', 'Curl (Deleted)', null);
      final all = await db.watchAllLogsWithWorkoutAndExercise().first;
      expect(all.single.exercise.name, 'Curl (Deleted)');
      expect(all.single.exercise.isDeleted, isTrue);
    });
  });

  group('finishWorkout', () {
    final manager = WorkoutManager();
    late AppDatabase db;
    late Directory dir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dir = await Directory.systemTemp.createTemp('finish_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      db = AppDatabase.forTesting(NativeDatabase.memory());
      DatabaseService().db = db;
      manager.startWorkout();
    });

    tearDown(() async {
      if (manager.isActive) await manager.discardWorkout();
      await WorkoutDraftStore().load();
      await db.close();
      await dir.delete(recursive: true);
    });

    test('links saved sets to the existing exercise row', () async {
      await _addExercise(db, 'bench', 'Bench Press');
      manager.addExercise(model.Exercise(id: 'bench', name: 'Bench Press', lastLog: '', category: 'Chest'));
      manager.addLogsForExercise('Bench Press', [
        {'weight': 60, 'reps': 8, 'isCompleted': 1},
        {'weight': 0, 'reps': 0, 'isCompleted': 0}, // empty: not saved
      ]);

      await manager.finishWorkout();

      final logs = await db.select(db.exerciseLogs).get();
      expect(logs.single.exerciseId, 'bench');
      expect(logs.single.exerciseName, 'Bench Press');
    });

    test('"Start New" keeps old history apart from the new exercise', () async {
      await _addExercise(db, 'bench_old', 'Bench Press', isDeleted: true);
      await _addLog(db, 'w_old', 'Bench Press', 'bench_old');

      // "Start New" replaces the deleted row under the same id.
      manager.addExercise(model.Exercise(id: 'bench_old', name: 'Bench Press', lastLog: '', category: 'Chest'));
      manager.registerPendingCatalogEntry(
        'Bench Press',
        const PendingCatalogEntry(kind: PendingCatalogKind.recreate, exerciseId: 'bench_old', replacedName: 'Bench Press'),
      );
      manager.addLogsForExercise('Bench Press', [
        {'weight': 70, 'reps': 5, 'isCompleted': 1},
      ]);

      await manager.finishWorkout();

      final logs = await db.select(db.exerciseLogs).get();
      final byWorkout = {for (final l in logs) l.workoutId: l};
      expect(byWorkout['w_old']!.exerciseId, isNull);
      expect(byWorkout['w_old']!.exerciseName, 'Bench Press (Deleted)');
      final fresh = logs.firstWhere((l) => l.workoutId != 'w_old');
      expect(fresh.exerciseId, 'bench_old');
      expect(fresh.exerciseName, 'Bench Press');
      expect(await db.getLogsForExercise('Bench Press'), [fresh]);
    });
  });

  group('ensureExerciseRow (adding to a past workout)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });
    tearDown(() => db.close());

    Future<String> ensure(String id, String name) =>
        db.ensureExerciseRow(id: id, name: name, category: 'Chest', muscles: const ['Chest']);

    test('reuses the active row with that name', () async {
      await _addExercise(db, 'custom_bench', 'Bench Press');
      expect(await ensure('bench', 'Bench Press'), 'custom_bench');
      expect(await db.select(db.exercises).get(), hasLength(1));
    });

    test('brings a deleted row back with its history', () async {
      await _addExercise(db, 'bench', 'Bench Press', isDeleted: true, isTracked: false);
      expect(await ensure('bench', 'Bench Press'), 'bench');
      final row = await (db.select(db.exercises)..where((t) => t.id.equals('bench'))).getSingle();
      expect(row.isDeleted, isFalse);
      expect(row.isTracked, isTrue);
    });

    test('creates a missing row', () async {
      expect(await ensure('bench', 'Bench Press'), 'bench');
      final row = await db.select(db.exercises).getSingle();
      expect(row.name, 'Bench Press');
    });

    test('never overwrites a differently named row that has the id', () async {
      await _addExercise(db, 'bench', 'My Bench');
      final id = await ensure('bench', 'Bench Press');
      expect(id, isNot('bench'));
      final names = (await db.select(db.exercises).get()).map((e) => e.name);
      expect(names, containsAll(['My Bench', 'Bench Press']));
    });
  });
}
