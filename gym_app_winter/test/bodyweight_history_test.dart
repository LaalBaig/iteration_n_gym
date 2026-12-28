import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The tables touched by the v14 step, exactly as v13 created them.
const _v13Schema = [
  'CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "category" TEXT NOT NULL, "last_log" TEXT NOT NULL, "is_deleted" INTEGER NOT NULL DEFAULT 0 CHECK ("is_deleted" IN (0, 1)), "is_tracked" INTEGER NOT NULL DEFAULT 1 CHECK ("is_tracked" IN (0, 1)), "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "workouts" ("id" TEXT NOT NULL, "start_time" INTEGER NOT NULL, "end_time" INTEGER NULL, "is_standalone" INTEGER NOT NULL DEFAULT 0 CHECK ("is_standalone" IN (0, 1)), "description" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "exercise_logs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "workout_id" TEXT NOT NULL, "exercise_id" TEXT NULL, "exercise_name" TEXT NOT NULL, "set_number" INTEGER NOT NULL, "weight" REAL NOT NULL, "reps" INTEGER NOT NULL, "time" INTEGER NULL, "notes" TEXT NULL)',
  'CREATE TABLE "routines" ("id" TEXT NOT NULL, "title" TEXT NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "routine_exercises" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "routine_id" TEXT NOT NULL, "exercise_name" TEXT NOT NULL, "category" TEXT NOT NULL, "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, "exercise_order" INTEGER NOT NULL, "sets" TEXT NULL)',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final interrupted in [false, true]) {
    test('v13 → v15 keeps every workout${interrupted ? ' after an interrupted upgrade' : ''}', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
        for (final sql in _v13Schema) {
          raw.execute(sql);
        }
        if (interrupted) {
          raw.execute('ALTER TABLE workouts ADD COLUMN bodyweight_kg REAL NULL');
          raw.execute('ALTER TABLE exercise_logs ADD COLUMN logged_as TEXT NULL');
        }
        raw.execute("INSERT INTO workouts (id, start_time, description) VALUES ('w1', 0, 'Leg day'), ('w2', 100, NULL)");
        raw.execute("INSERT INTO exercise_logs (workout_id, exercise_id, exercise_name, set_number, weight, reps) VALUES ('w1', 'squat', 'Squat', 1, 100, 5)");
        raw.execute('PRAGMA user_version = 13');
      }));
      addTearDown(db.close);

      final workouts = await db.select(db.workouts).get();
      expect(workouts.map((w) => w.id), ['w1', 'w2']);
      expect(workouts.first.description, 'Leg day');
      expect(workouts.map((w) => w.bodyweightKg), [null, null]);
      final log = (await db.select(db.exerciseLogs).get()).single;
      expect((log.exerciseId, log.weight, log.reps, log.loggedAs), ('squat', 100, 5, null));

      await db.fillMissingBodyweight(80);
      expect((await db.select(db.workouts).get()).map((w) => w.bodyweightKg), [80, 80]);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, 15);
    });
  }

  group('changing bodyweight', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Bodyweight.kg.value = null;
      db = AppDatabase.forTesting(NativeDatabase.memory());
      DatabaseService().db = db;
    });
    tearDown(() async {
      Bodyweight.kg.value = null;
      await db.close();
    });

    Future<void> addWorkout(String id) =>
        db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: DateTime(2026), bodyweightKg: Value(Bodyweight.kg.value)));
    Future<double?> weightOf(String id) async => (await db.getWorkoutById(id))!.bodyweightKg;

    test('leaves past workouts alone and applies to new ones', () async {
      await Bodyweight.set(80);
      await addWorkout('before');
      await Bodyweight.set(75);
      await addWorkout('after');
      expect(await weightOf('before'), 80);
      expect(await weightOf('after'), 75);
    });

    test('the first weight ever entered also covers earlier workouts, once', () async {
      await addWorkout('early');
      await Bodyweight.set(80);
      expect(await weightOf('early'), 80);
      await Bodyweight.set(75);
      expect(await weightOf('early'), 80);
    });

    test('a workout the startup fill missed gets the old weight, not the new one', () async {
      Bodyweight.kg.value = 80; // loaded from prefs
      await db.insertWorkout(WorkoutsCompanion.insert(id: 'old', startTime: DateTime(2025)));
      await Bodyweight.set(75);
      expect(await weightOf('old'), 80);
    });

    test('deleting a workout and undoing keeps its weight', () async {
      await Bodyweight.set(80);
      await addWorkout('w');
      final workout = (await db.getWorkoutById('w'))!;
      await db.deleteWorkout('w');
      await Bodyweight.set(75);
      await db.restoreWorkout(workout, []);
      expect(await weightOf('w'), 80);
    });

    test('finishWorkout records the current weight', () async {
      final dir = await Directory.systemTemp.createTemp('bodyweight_test');
      WorkoutDraftStore.directoryProvider = () async => dir;
      addTearDown(() async {
        await WorkoutDraftStore().load(); // drains the store's write queue
        await dir.delete(recursive: true);
      });
      await Bodyweight.set(80);
      final manager = WorkoutManager()..startWorkout();
      manager.addExercise(Exercise(id: 'pu', name: 'Push Up', lastLog: '', category: 'Chest', exerciseType: 'Bodyweight'));
      manager.addLogsForExercise('Push Up', [
        {'weight': 0, 'reps': 10, 'isCompleted': 1},
      ]);
      expect(manager.totalVolume, 800);
      final id = await manager.finishWorkout();
      expect(await weightOf(id), 80);
    });
  });
}
