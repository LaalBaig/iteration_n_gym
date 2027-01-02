import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_sqflite/drift_sqflite.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:intl/intl.dart';

part 'database.g.dart'; // This will be generated

// 1. Tables (The "Blueprints")
@DataClassName('Exercise') // This tells Drift to name the class "Exercise"
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get category => text()();
  TextColumn get lastLog => text()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isTracked => boolean().withDefault(const Constant(true))();
  TextColumn get exerciseType => text().nullable()();
  TextColumn get trackingType => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MuscleGroup')
class MuscleGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseMuscleGroup')
class ExerciseMuscleGroups extends Table {
  TextColumn get exerciseId => text().references(Exercises, #id)();
  TextColumn get muscleGroupId => text().references(MuscleGroups, #id)();
  IntColumn get role => integer()(); // 1 = Primary, 2 = Secondary, 3 = Stabilizer

  @override
  Set<Column> get primaryKey => {exerciseId, muscleGroupId};
}

class Workouts extends Table {
  TextColumn get id => text()(); // Your Unix timestamp/ID
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  BoolColumn get isStandalone => boolean().withDefault(const Constant(false))();
  TextColumn get description => text().nullable()();
  /// The user's bodyweight when this workout was logged. Volume for
  /// bodyweight exercises uses this, so changing the weight in Profile never
  /// rewrites history. Null while no bodyweight has ever been entered.
  RealColumn get bodyweightKg => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class ExerciseLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get workoutId => text().references(Workouts, #id)();
  /// The `Exercises` row this set belongs to. Null once that exercise is
  /// permanently deleted (or for legacy logs no row ever matched). Not a
  /// declared FK, because rows get deleted while their history stays.
  TextColumn get exerciseId => text().nullable()();
  /// Display name at the time of logging. Still used to label history
  /// whose exercise is gone (relabelled "[Name] (Deleted)").
  TextColumn get exerciseName => text()();
  IntColumn get setNumber => integer()();
  RealColumn get weight => real()();
  IntColumn get reps => integer()();
  IntColumn get time => integer().nullable()();
  TextColumn get notes => text().nullable()();
  /// How this set was logged (a `LogSetCardVariant` name), recorded only when
  /// the exercise's type is changed later. Null = the exercise's current type.
  /// Read it through `loggedVariant()`.
  TextColumn get loggedAs => text().nullable()();
}

@DataClassName('Routine')
class Routines extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 100)();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RoutineExercise')
class RoutineExercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get routineId => text().references(Routines, #id)();
  TextColumn get exerciseName => text()();
  TextColumn get category => text()();
  TextColumn get exerciseType => text().nullable()();
  TextColumn get trackingType => text().nullable()();
  IntColumn get exerciseOrder => integer()();
  TextColumn get sets => text().nullable()();
}

class RoutineWithExercises {
  final Routine routine;
  final List<RoutineExercise> exercises;

  RoutineWithExercises({required this.routine, required this.exercises});
}

@DriftDatabase(tables: [
  Exercises,
  Workouts,
  ExerciseLogs,
  MuscleGroups,
  ExerciseMuscleGroups,
  Routines,
  RoutineExercises
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For tests: run against any executor, e.g. an in-memory database.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(exercises, exercises.isDeleted);
          }
          if (from < 3) {
            await m.createTable(muscleGroups);
            await m.createTable(exerciseMuscleGroups);
            
            // Migrate existing categories into MuscleGroups
            final allExercises = await select(exercises).get();
            final uniqueCategories = allExercises.map((e) => e.category).toSet();
            
            final categoryToId = <String, String>{};
            var counter = 0;
            for (final category in uniqueCategories) {
              final id = '${DateTime.now().millisecondsSinceEpoch}_${counter++}';
              await into(muscleGroups).insert(MuscleGroupsCompanion.insert(
                id: id,
                name: category,
              ));
              categoryToId[category] = id;
            }
            
            for (final exercise in allExercises) {
              final muscleId = categoryToId[exercise.category];
              if (muscleId != null) {
                await into(exerciseMuscleGroups).insert(ExerciseMuscleGroupsCompanion.insert(
                  exerciseId: exercise.id,
                  muscleGroupId: muscleId,
                  role: 1, // Set migrated categories as Primary (1)
                ));
              }
            }
          }
          if (from < 4) {
            await m.addColumn(exercises, exercises.exerciseType);
            await m.addColumn(exercises, exercises.trackingType);
          }
          if (from < 5) {
            await m.addColumn(workouts, workouts.isStandalone);
          }
          if (from < 6) {
            await m.addColumn(workouts, workouts.description);
          }
          if (from < 7) {
            await m.createTable(routines);
            await m.createTable(routineExercises);
          }
          if (from < 8) {
            try {
              await m.drop(routines);
            } catch (_) {}
            try {
              await m.drop(routineExercises);
            } catch (_) {}
            await m.createTable(routines);
            await m.createTable(routineExercises);
          }
          if (from < 9) {
            try {
              await m.drop(routines);
            } catch (_) {}
            try {
              await m.drop(routineExercises);
            } catch (_) {}
            await m.createTable(routines);
            await m.createTable(routineExercises);
          }
          if (from < 10) {
            await m.addColumn(exercises, exercises.isTracked);
          }
          if (from < 11) {
            await m.addColumn(exerciseLogs, exerciseLogs.time);

            // Migrate existing timed exercises to use time column instead of weight
            final timedExercises = await (select(exercises)..where((t) =>
              t.category.equals('Timed') |
              t.category.equals('Cardio') |
              t.trackingType.equals('Time Based') |
              t.trackingType.equals('Timed')
            )).get();

            final timedExerciseNames = timedExercises.map((e) => e.name).toSet().toList();

            if (timedExerciseNames.isNotEmpty) {
               final inClause = timedExerciseNames.map((e) => "'${e.replaceAll("'", "''")}'").join(', ');
               await customStatement(
                 'UPDATE exercise_logs SET time = CAST(weight AS INTEGER), weight = 0.0 WHERE exercise_name IN ($inClause)'
               );
            }
          }
          if (from < 12) {
            await m.addColumn(exerciseLogs, exerciseLogs.notes);
          }
          if (from < 13) {
            // Must be safe to re-run: drift only writes user_version after the
            // whole open succeeds, with no transaction around it, so a launch
            // killed mid-upgrade leaves this column in place under v12.
            if (!await _hasColumn('exercise_logs', 'exercise_id')) {
              await m.addColumn(exerciseLogs, exerciseLogs.exerciseId);
            }
            // Link existing history by name, using the same row preference as
            // the app's name lookups: live rows first, then tracked ones.
            // "(Deleted)" logs match no row and stay unlinked.
            await customStatement('''
              UPDATE exercise_logs SET exercise_id = (
                SELECT e.id FROM exercises e
                WHERE e.name = exercise_logs.exercise_name
                ORDER BY e.is_deleted ASC, e.is_tracked DESC, e.id ASC
                LIMIT 1
              )
              WHERE exercise_id IS NULL
            ''');
          }
          if (from < 14) {
            // Re-runnable, as above. The values come from the app's prefs, so
            // main() fills them in through fillMissingBodyweight().
            if (!await _hasColumn('workouts', 'bodyweight_kg')) {
              await m.addColumn(workouts, workouts.bodyweightKg);
            }
          }
          if (from < 15) {
            // Re-runnable, as above. Null is right for every existing set.
            if (!await _hasColumn('exercise_logs', 'logged_as')) {
              await m.addColumn(exerciseLogs, exerciseLogs.loggedAs);
            }
          }
          await _createIndexes();
        },
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes();
        },
        beforeOpen: (details) async {
          final defaultIds = ['default_upper_body_a', 'default_lower_body_a', 'default_core_cardio'];
          await (delete(routineExercises)..where((t) => t.routineId.isIn(defaultIds))).go();
          await (delete(routines)..where((t) => t.id.isIn(defaultIds))).go();
        },
      );

  Future<void> _createIndexes() => customStatement(
      'CREATE INDEX IF NOT EXISTS idx_exercise_logs_exercise_id ON exercise_logs (exercise_id)');

  // `PRAGMA table_info(...)`, not the pragma_table_info() function: that
  // needs SQLite 3.16, newer than what older Android versions ship.
  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }

  /// The row a name-based lookup means: a live exercise if there is one,
  /// otherwise a (recently) deleted one. Null when no row has the name.
  Future<String?> resolveExerciseId(String name) async {
    final rows = await (select(exercises)
          ..where((t) => t.name.equals(name))
          ..orderBy([
            (t) => OrderingTerm.asc(t.isDeleted),
            (t) => OrderingTerm.desc(t.isTracked),
            (t) => OrderingTerm.asc(t.id),
          ])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first.id;
  }

  /// Logs for the exercise [name] refers to, matched by id. With no row for
  /// the name (e.g. "Bench (Deleted)"), falls back to unlinked logs under it.
  Expression<bool> _logsFor(String? exerciseId, String name) => exerciseId != null
      ? exerciseLogs.exerciseId.equals(exerciseId)
      : exerciseLogs.exerciseId.isNull() & exerciseLogs.exerciseName.equals(name);

  /// Unlinks an exercise's history before its row is deleted and relabels it
  /// "[Name] (Deleted)", so a new exercise with the same name starts clean.
  Future<void> _detachLogs(String id, String name) async {
    await (update(exerciseLogs)
          ..where((t) => t.exerciseId.equals(id) | (t.exerciseId.isNull() & t.exerciseName.equals(name))))
        .write(ExerciseLogsCompanion(
      exerciseId: const Value(null),
      exerciseName: Value('$name (Deleted)'),
    ));
  }

  /// The exercises in the user's list, or with [deleted] those in "Recently
  /// deleted", each with its muscles and the start of the last workout it was
  /// in. In no order.
  Stream<List<ListedExercise>> watchListedExercises({bool deleted = false}) {
    final last = workouts.startTime.max();
    final query = select(exercises).join([
      leftOuterJoin(exerciseLogs, exerciseLogs.exerciseId.equalsExp(exercises.id), useColumns: false),
      leftOuterJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId), useColumns: false),
      // Only so that a change of muscles is seen.
      leftOuterJoin(exerciseMuscleGroups, exerciseMuscleGroups.exerciseId.equalsExp(exercises.id), useColumns: false),
    ])
      ..addColumns([last])
      ..where(exercises.isDeleted.equals(deleted) & exercises.isTracked.equals(true))
      ..groupBy([exercises.id]);
    return query.watch().asyncMap((rows) async {
      final muscles = await _musclesByExerciseId();
      return [
        for (final row in rows)
          (
            exercise: row.readTable(exercises),
            muscles: muscles[row.readTable(exercises).id] ?? const [],
            last: row.read(last),
          ),
      ];
    });
  }

  Stream<List<Exercise>> watchAllExercises() {
    final query = select(exercises)..where((t) {
      return t.isDeleted.equals(false) & t.isTracked.equals(true);
    });
    return query.watch();
  }

  Stream<List<Exercise>> watchRecentlyDeletedExercises() {
    final query = select(exercises)..where((t) {
      return t.isDeleted.equals(true) & t.isTracked.equals(true);
    });
    return query.watch();
  }
  Future<Exercise?> getDeletedExerciseByName(String name) async {
    final list = await (select(exercises)..where((t) => t.name.equals(name) & t.isDeleted.equals(true))).get();
    return list.isEmpty ? null : list.first;
  }
  Future<int> addExercise(ExercisesCompanion entry) => into(exercises).insert(entry, mode: InsertMode.insertOrReplace);

  /// One-time repair for rows saved before `exerciseType`/`trackingType`
  /// were reliably persisted (e.g. logged pre-migration) — without this,
  /// bodyweight exercises silently drop out of volume calculations because
  /// they're indistinguishable from a plain weighted exercise.
  Future<void> backfillExerciseMetadata(Map<String, ({String? exerciseType, String? trackingType})> catalogByName) async {
    final rows = await (select(exercises)
          ..where((t) => t.exerciseType.isNull() | t.trackingType.isNull()))
        .get();

    for (final row in rows) {
      final catalogEntry = catalogByName[row.name];
      if (catalogEntry == null) continue;
      final newExerciseType = row.exerciseType ?? catalogEntry.exerciseType;
      final newTrackingType = row.trackingType ?? catalogEntry.trackingType;
      if (newExerciseType == row.exerciseType && newTrackingType == row.trackingType) continue;

      await (update(exercises)..where((t) => t.id.equals(row.id))).write(
        ExercisesCompanion(
          exerciseType: Value(newExerciseType),
          trackingType: Value(newTrackingType),
        ),
      );
    }
  }

  Future<void> addExerciseWithMuscles(ExercisesCompanion entry, List<String> muscleNames) async {
    await transaction(() async {
      await into(exercises).insert(entry, mode: InsertMode.insertOrReplace);
      await _setMuscles(entry.id.value, muscleNames);
    });
  }

  /// Replaces an exercise's muscles. The first name is the main muscle.
  /// Call inside a transaction.
  Future<void> _setMuscles(String exerciseId, List<String> muscleNames) async {
    await (delete(exerciseMuscleGroups)..where((t) => t.exerciseId.equals(exerciseId))).go();
    var role = 1;
    for (final muscleName in {...muscleNames}) {
      final existing = await (select(muscleGroups)..where((t) => t.name.equals(muscleName))).getSingleOrNull();
      final muscleId = existing?.id ?? '${DateTime.now().millisecondsSinceEpoch}_${muscleName.hashCode}';
      if (existing == null) {
        await into(muscleGroups).insert(MuscleGroupsCompanion.insert(id: muscleId, name: muscleName));
      }
      await into(exerciseMuscleGroups).insert(ExerciseMuscleGroupsCompanion.insert(
        exerciseId: exerciseId,
        muscleGroupId: muscleId,
        role: role,
      ));
      role = 2;
    }
  }

  /// Startup repair: the "Log Exercise" button used to store the seconds of a
  /// timed set in `weight` and leave `time` empty, so Stats missed them. Moves
  /// them over. A repaired row no longer matches, so running it again changes
  /// nothing. Run it after [backfillExerciseMetadata], which fills in the
  /// types this relies on. Sets whose exercise row is gone are left alone:
  /// nothing says whether their number was seconds or kg.
  Future<int> repairTimedLogs() => customUpdate(
        '''
        UPDATE exercise_logs SET time = CAST(weight AS INTEGER), weight = 0
        WHERE COALESCE(time, 0) = 0 AND reps = 0 AND weight >= 1
          AND COALESCE(logged_as, 'timed') = 'timed'
          AND exercise_id IN (
            SELECT id FROM exercises
            WHERE LOWER(COALESCE(tracking_type, '')) IN ('time based', 'timed')
              OR LOWER(category) IN ('timed', 'cardio')
          )
        ''',
        updates: {exerciseLogs},
        updateKind: UpdateKind.update,
      );

  /// Startup repair: ready-made routines used names that are not in the catalog
  /// ("Bench Press (Barbell)"), so logging one made a second exercise. Moves
  /// saved routines, exercises and their sets to the catalog's names
  /// ([newNames]: old → new). All or nothing, and a second run finds nothing.
  ///
  /// An exercise only the old name has is renamed. If the user has both, the
  /// sets move to the catalog one and the old row goes, except for a name in
  /// [keepApart] when both have sets. Left alone: names the user gave a custom
  /// exercise, and deleted exercises. Run it before [syncCatalogMuscles], which
  /// gives a renamed exercise its muscles.
  Future<void> moveToCatalogNames(
    Map<String, String> newNames,
    Map<String, ({String category, String? exerciseType, String? trackingType})> catalogByName, {
    Set<String> keepApart = const {},
  }) async {
    await transaction(() async {
      var moved = false;
      for (final MapEntry(key: oldName, value: newName) in newNames.entries) {
        final entry = catalogByName[newName];
        if (entry == null) continue;
        final rows = await (select(exercises)..where((t) => t.name.isIn([oldName, newName]))).get();
        if (rows.any((r) => isCustomExerciseId(r.id))) continue;
        bool isVisible(Exercise r) => !r.isDeleted && r.isTracked;
        final current = rows.where((r) => r.name == newName).toList();
        // Deleted under its real name: nothing may come back under that name.
        if (current.isNotEmpty && !current.any(isVisible)) continue;

        if (keepApart.contains(oldName)) {
          final visible = rows.where(isVisible);
          if (await _hasLogs(visible.where((r) => r.name == oldName)) &&
              await _hasLogs(visible.where((r) => r.name == newName))) {
            continue;
          }
        }

        await _renameInRoutines(oldName, newName, entry);

        var targetId = current.where(isVisible).firstOrNull?.id;
        for (final old in rows.where((r) => r.name == oldName && isVisible(r))) {
          moved = true;
          if (targetId == null) {
            targetId = old.id;
            await (update(exercises)..where((t) => t.id.equals(old.id))).write(ExercisesCompanion(
              name: Value(newName),
              category: Value(entry.category),
              exerciseType: Value(entry.exerciseType),
              trackingType: Value(entry.trackingType),
            ));
            await (update(exerciseLogs)..where((t) => t.exerciseId.equals(old.id)))
                .write(ExerciseLogsCompanion(exerciseName: Value(newName)));
          } else {
            await _mergeLogs(from: old.id, into: targetId, name: newName);
            await (delete(exerciseMuscleGroups)..where((t) => t.exerciseId.equals(old.id))).go();
            await (delete(exercises)..where((t) => t.id.equals(old.id))).go();
          }
        }
      }
      if (moved) await refreshLastLogs();
    });
  }

  Future<bool> _hasLogs(Iterable<Exercise> rows) async =>
      (await (select(exerciseLogs)
                ..where((t) => t.exerciseId.isIn([for (final r in rows) r.id]))
                ..limit(1))
              .get())
          .isNotEmpty;

  /// Renames an exercise in every routine. A routine can hold an exercise only
  /// once, so one that already has [newName] gets the planned sets added to it.
  Future<void> _renameInRoutines(
    String oldName,
    String newName,
    ({String category, String? exerciseType, String? trackingType}) entry,
  ) async {
    for (final row in await (select(routineExercises)..where((t) => t.exerciseName.equals(oldName))).get()) {
      final same = await (select(routineExercises)
            ..where((t) => t.routineId.equals(row.routineId) & t.exerciseName.equals(newName))
            ..limit(1))
          .getSingleOrNull();
      if (same == null) {
        await (update(routineExercises)..where((t) => t.id.equals(row.id))).write(RoutineExercisesCompanion(
          exerciseName: Value(newName),
          category: Value(entry.category),
          exerciseType: Value(entry.exerciseType),
          trackingType: Value(entry.trackingType),
        ));
      } else {
        await (update(routineExercises)..where((t) => t.id.equals(same.id))).write(RoutineExercisesCompanion(
          sets: Value(jsonEncode([..._plannedSets(same.sets), ..._plannedSets(row.sets)])),
        ));
        await (delete(routineExercises)..where((t) => t.id.equals(row.id))).go();
      }
    }
  }

  static List<dynamic> _plannedSets(String? sets) {
    try {
      return jsonDecode(sets ?? '[]') as List;
    } catch (_) {
      return const [];
    }
  }

  /// Gives the sets of exercise [from] to [into]. In a workout that has both,
  /// the sets are numbered again (the note is found through set 1) and set 1
  /// gets both notes. Call inside a transaction.
  Future<void> _mergeLogs({required String from, required String into, required String name}) async {
    final workoutsOf = selectOnly(exerciseLogs, distinct: true)
      ..addColumns([exerciseLogs.workoutId])
      ..where(exerciseLogs.exerciseId.equals(into));
    final shared = {for (final row in await workoutsOf.get()) row.read(exerciseLogs.workoutId)!};
    final movedLogs = await (select(exerciseLogs)..where((t) => t.exerciseId.equals(from))).get();
    shared.retainAll({for (final log in movedLogs) log.workoutId});

    await (update(exerciseLogs)..where((t) => t.exerciseId.equals(from)))
        .write(ExerciseLogsCompanion(exerciseId: Value(into), exerciseName: Value(name)));

    for (final workoutId in shared) {
      final logs = await (select(exerciseLogs)
            ..where((t) => t.workoutId.equals(workoutId) & t.exerciseId.equals(into))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();
      final notes = {
        for (final log in logs)
          if ((log.notes ?? '').trim().isNotEmpty) log.notes!.trim(),
      };
      for (final (i, log) in logs.indexed) {
        await (update(exerciseLogs)..where((t) => t.id.equals(log.id))).write(ExerciseLogsCompanion(
          setNumber: Value(i + 1),
          notes: Value(i == 0 && notes.isNotEmpty ? notes.join('\n') : null),
        ));
      }
    }
  }

  /// Startup repair: gives exercises that came from the catalog the catalog's
  /// current muscles. Older rows have none, or only their category from the v3
  /// migration, so their sets counted for the wrong muscle. Custom exercises
  /// belong to the user and are never touched. Writes only rows that differ.
  Future<void> syncCatalogMuscles(Map<String, List<String>> musclesByName) async {
    await transaction(() async {
      final current = await _musclesByExerciseId();
      for (final row in await select(exercises).get()) {
        final wanted = musclesByName[row.name];
        if (wanted == null || wanted.isEmpty || isCustomExerciseId(row.id)) continue;
        if (listEquals(current[row.id], wanted)) continue;
        await _setMuscles(row.id, wanted);
      }
    });
  }

  Future<Map<String, List<String>>> _musclesByExerciseId() async {
    final query = select(exerciseMuscleGroups).join([
      innerJoin(muscleGroups, muscleGroups.id.equalsExp(exerciseMuscleGroups.muscleGroupId)),
    ])
      ..orderBy(_muscleOrder);
    final byId = <String, List<String>>{};
    for (final row in await query.get()) {
      (byId[row.readTable(exerciseMuscleGroups).exerciseId] ??= []).add(row.readTable(muscleGroups).name);
    }
    return byId;
  }

  /// Main muscle first, then the others as they were picked.
  List<OrderingTerm> get _muscleOrder =>
      [OrderingTerm.asc(exerciseMuscleGroups.role), OrderingTerm.asc(exerciseMuscleGroups.rowId)];

  /// Changes a custom exercise's name, category and muscles, and the name in
  /// everything saved that repeats it: its logs, and routines (which know
  /// exercises only by name). The active workout is in memory: also call
  /// `WorkoutManager.renameExercise`.
  ///
  /// With [newType] it also changes how the exercise is logged. Its existing
  /// sets are marked with [previousType] and otherwise left as they are.
  /// Planned values in routines are cleared (60 kg must not become 60 s), but
  /// the number of sets stays. Not for an exercise in the active workout.
  Future<void> updateCustomExercise({
    required String id,
    required String name,
    required String category,
    required List<String> muscles,
    ({String exerciseType, String trackingType})? newType,
    String? previousType,
  }) async {
    assert((newType == null) == (previousType == null));
    await transaction(() async {
      final old = await (select(exercises)..where((t) => t.id.equals(id))).getSingle();
      await (update(exercises)..where((t) => t.id.equals(id)))
          .write(ExercisesCompanion(name: Value(name), category: Value(category)));
      await _setMuscles(id, muscles);
      await (update(exerciseLogs)..where((t) => t.exerciseId.equals(id)))
          .write(ExerciseLogsCompanion(exerciseName: Value(name)));
      await (update(routineExercises)..where((t) => t.exerciseName.equals(old.name)))
          .write(RoutineExercisesCompanion(exerciseName: Value(name), category: Value(category)));
      if (newType == null) return;

      await (update(exercises)..where((t) => t.id.equals(id))).write(ExercisesCompanion(
        exerciseType: Value(newType.exerciseType),
        trackingType: Value(newType.trackingType),
      ));
      // Sets marked by an earlier change keep their mark.
      await (update(exerciseLogs)..where((t) => t.exerciseId.equals(id) & t.loggedAs.isNull()))
          .write(ExerciseLogsCompanion(loggedAs: Value(previousType)));
      final planned = await (select(routineExercises)..where((t) => t.exerciseName.equals(name))).get();
      for (final row in planned) {
        await (update(routineExercises)..where((t) => t.id.equals(row.id))).write(RoutineExercisesCompanion(
          exerciseType: Value(newType.exerciseType),
          trackingType: Value(newType.trackingType),
          sets: Value(_emptyPlannedSets(row.sets)),
        ));
      }
    });
  }

  static String _emptyPlannedSets(String? sets) {
    var count = 1;
    try {
      count = (jsonDecode(sets ?? '[]') as List).length;
    } catch (_) {
      // Unreadable: one empty set, as for a new exercise.
    }
    return jsonEncode([
      for (var i = 0; i < (count < 1 ? 1 : count); i++) {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0},
    ]);
  }

  /// Whether a routine has an exercise with this name (any case).
  Future<bool> isNameUsedInRoutine(String name) async {
    final rows = await (select(routineExercises)
          ..where((t) => t.exerciseName.lower().equals(name.toLowerCase()))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  Future<void> deleteExercise(String id) => (delete(exercises)..where((t) => t.id.equals(id))).go();
  Future<void> softDeleteExercise(String id) =>
      (update(exercises)..where((t) => t.id.equals(id))).write(
        const ExercisesCompanion(isDeleted: Value(true)),
      );
  Future<void> restoreExercise(String id) =>
      (update(exercises)..where((t) => t.id.equals(id))).write(
        const ExercisesCompanion(
          isDeleted: Value(false),
          isTracked: Value(true),
        ),
      );
  Future<void> untrackCustomExercise(String id) =>
      (update(exercises)..where((t) => t.id.equals(id))).write(
        const ExercisesCompanion(
          isDeleted: Value(true),
          isTracked: Value(false),
        ),
      );
  Future<void> deleteCustomExerciseTemplate(String id) async {
    await transaction(() async {
      final exercise = await (select(exercises)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (exercise != null) {
        await _detachLogs(id, exercise.name);
      }
      await (delete(exerciseMuscleGroups)..where((t) => t.exerciseId.equals(id))).go();
      await (delete(exercises)..where((t) => t.id.equals(id))).go();
    });
  }
  Future<void> deleteExercisePermanently(String id, String name) async {
    await transaction(() async {
      await (delete(exerciseMuscleGroups)..where((t) => t.exerciseId.equals(id))).go();
      // Unlink + relabel history so a recreated exercise starts clean
      await _detachLogs(id, name);
      await (delete(exercises)..where((t) => t.id.equals(id))).go();
    });
  }

  // Muscle Group queries
  Future<List<MuscleTarget>> getMusclesForExercise(String exerciseId) {
    final query = select(exerciseMuscleGroups).join([
      innerJoin(muscleGroups, muscleGroups.id.equalsExp(exerciseMuscleGroups.muscleGroupId)),
    ])..where(exerciseMuscleGroups.exerciseId.equals(exerciseId))
      ..orderBy(_muscleOrder);

    return query.map((row) {
      return MuscleTarget(
        muscle: row.readTable(muscleGroups),
        role: row.readTable(exerciseMuscleGroups).role,
      );
    }).get();
  }

  Future<List<Exercise>> getExercisesByMuscle(String muscleGroupId, {int? specificRole}) {
    final query = select(exercises).join([
      innerJoin(exerciseMuscleGroups, exerciseMuscleGroups.exerciseId.equalsExp(exercises.id)),
    ])..where(exerciseMuscleGroups.muscleGroupId.equals(muscleGroupId));
    
    if (specificRole != null) {
      query.where(exerciseMuscleGroups.role.equals(specificRole));
    }

    return query.map((row) => row.readTable(exercises)).get();
  }

  // Workout queries
  Stream<List<Workout>> watchAllWorkouts() =>
      (select(workouts)..where((t) => t.isStandalone.equals(false))..orderBy([(t) => OrderingTerm.desc(t.startTime)])).watch();
  Future<int> insertWorkout(WorkoutsCompanion entry) => into(workouts).insert(entry);

  /// Gives workouts that have no recorded bodyweight [kg], the best estimate
  /// there is. Workouts that already have one are never changed.
  Future<void> fillMissingBodyweight(double kg) =>
      (update(workouts)..where((t) => t.bodyweightKg.isNull())).write(WorkoutsCompanion(bodyweightKg: Value(kg)));

  Future<Workout?> getWorkoutById(String workoutId) =>
      (select(workouts)..where((t) => t.id.equals(workoutId))).getSingleOrNull();
  Future<void> deleteWorkout(String workoutId) async {
    await transaction(() async {
      await (delete(exerciseLogs)..where((t) => t.workoutId.equals(workoutId))).go();
      await (delete(workouts)..where((t) => t.id.equals(workoutId))).go();
      await refreshLastLogs();
    });
  }

  /// Format of `Exercises.lastLog`, e.g. "3 Nov 7:05 PM".
  static String formatLastLog(DateTime at) => DateFormat('d MMM h:mm a').format(at);

  /// Recomputes every exercise's "last logged" label from the history that
  /// remains, so deleting or editing workouts can't leave stale dates. Only
  /// rows whose label actually changes are written.
  Future<void> refreshLastLogs() async {
    final latest = coalesce([workouts.endTime, workouts.startTime]).max();
    final query = selectOnly(exerciseLogs).join([
      innerJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
    ])
      ..addColumns([exerciseLogs.exerciseId, latest])
      ..where(exerciseLogs.exerciseId.isNotNull())
      ..groupBy([exerciseLogs.exerciseId]);
    final latestById = {
      for (final row in await query.get()) row.read(exerciseLogs.exerciseId)!: row.read(latest),
    };

    for (final exercise in await select(exercises).get()) {
      final at = latestById[exercise.id];
      final label = at == null ? '' : formatLastLog(at);
      if (label != exercise.lastLog) {
        await (update(exercises)..where((t) => t.id.equals(exercise.id)))
            .write(ExercisesCompanion(lastLog: Value(label)));
      }
    }
  }

  /// All workouts, newest first, each with its sets in the order they were
  /// logged. Includes standalone ones ("Log Exercise" on the exercise page).
  Stream<List<WorkoutWithLogs>> watchWorkoutsWithLogs() {
    final query = select(workouts).join([
      leftOuterJoin(exerciseLogs, exerciseLogs.workoutId.equalsExp(workouts.id)),
    ])
      ..orderBy([OrderingTerm.desc(workouts.startTime), OrderingTerm.asc(exerciseLogs.id)]);
    return query.watch().map(_groupWorkoutRows);
  }

  Stream<WorkoutWithLogs?> watchWorkoutWithLogs(String workoutId) {
    final query = select(workouts).join([
      leftOuterJoin(exerciseLogs, exerciseLogs.workoutId.equalsExp(workouts.id)),
    ])
      ..where(workouts.id.equals(workoutId))
      ..orderBy([OrderingTerm.asc(exerciseLogs.id)]);
    return query.watch().map((rows) {
      final grouped = _groupWorkoutRows(rows);
      return grouped.isEmpty ? null : grouped.first;
    });
  }

  List<WorkoutWithLogs> _groupWorkoutRows(List<TypedResult> rows) {
    final byId = <String, WorkoutWithLogs>{};
    for (final row in rows) {
      final workout = row.readTable(workouts);
      final entry = byId.putIfAbsent(workout.id, () => WorkoutWithLogs(workout: workout, logs: []));
      final log = row.readTableOrNull(exerciseLogs);
      if (log != null) entry.logs.add(log);
    }
    return byId.values.toList();
  }

  /// The catalog row that logs of [name], added to a past workout, link to.
  /// Uses the active row with that name; otherwise brings a deleted one back
  /// (with its history), or creates the row. Called only for exercises that
  /// get sets, so adding then removing one leaves the catalog untouched.
  Future<String> ensureExerciseRow({
    required String id,
    required String name,
    required String category,
    String? exerciseType,
    String? trackingType,
    List<String> muscles = const [],
  }) async {
    final rows = await (select(exercises)..where((t) => t.name.equals(name) | t.id.equals(id))).get();
    final sameName = rows.where((r) => r.name == name).toList();
    final active = sameName.where((r) => !r.isDeleted).firstOrNull;
    if (active != null) return active.id;
    if (sameName.isNotEmpty) {
      await restoreExercise(sameName.first.id);
      return sameName.first.id;
    }
    // The id may belong to a differently named row; never overwrite it.
    final newId = rows.isEmpty ? id : '${id}_${DateTime.now().millisecondsSinceEpoch}';
    await addExerciseWithMuscles(
      ExercisesCompanion(
        id: Value(newId),
        name: Value(name),
        category: Value(category),
        lastLog: const Value(''),
        exerciseType: Value(exerciseType),
        trackingType: Value(trackingType),
      ),
      muscles,
    );
    return newId;
  }

  /// Saves an edited past workout: its times/description, and its sets
  /// replaced wholesale by [logs] (in display order), in one transaction.
  Future<void> updateWorkoutWithLogs({
    required String workoutId,
    required DateTime startTime,
    required DateTime endTime,
    required String? description,
    required List<ExerciseLogsCompanion> logs,
  }) async {
    await transaction(() async {
      await (update(workouts)..where((t) => t.id.equals(workoutId))).write(WorkoutsCompanion(
        startTime: Value(startTime),
        endTime: Value(endTime),
        description: Value(description),
      ));
      await (delete(exerciseLogs)..where((t) => t.workoutId.equals(workoutId))).go();
      for (final log in logs) {
        await into(exerciseLogs).insert(log.copyWith(workoutId: Value(workoutId)));
      }
      await refreshLastLogs();
    });
  }

  Future<void> clearAllHistory() async {
    await transaction(() async {
      await delete(exerciseLogs).go();
      await delete(workouts).go();
      await refreshLastLogs();
    });
  }
  Future<void> restoreWorkout(Workout workout, List<ExerciseLog> logs) async {
    await transaction(() async {
      await into(workouts).insert(workout, mode: InsertMode.insertOrReplace);
      for (final log in logs) {
        await into(exerciseLogs).insert(log, mode: InsertMode.insertOrReplace);
      }
      await refreshLastLogs();
    });
  }
  
  // Log queries
  Future<int> insertExerciseLog(ExerciseLogsCompanion entry) => into(exerciseLogs).insert(entry);
  Future<List<ExerciseLog>> getLogsForWorkout(String workoutId) =>
      (select(exerciseLogs)..where((t) => t.workoutId.equals(workoutId))).get();
  /// Newest workout first, each with its sets in order.
  Future<List<ExerciseLog>> getLogsForExercise(String name) async {
    final id = await resolveExerciseId(name);
    final query = select(exerciseLogs).join([
      leftOuterJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
    ])
      ..where(_logsFor(id, name))
      ..orderBy([OrderingTerm.desc(workouts.startTime), OrderingTerm.asc(exerciseLogs.setNumber)]);
    return query.map((row) => row.readTable(exerciseLogs)).get();
  }

  /// Names of the exercises of the latest workouts, the last used first.
  /// Names, because a row that came from a routine has not the catalog's id.
  Future<List<String>> recentExerciseNames({int limit = 20}) async {
    final last = workouts.startTime.max();
    final query = selectOnly(exerciseLogs).join([
      innerJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
      innerJoin(exercises, exercises.id.equalsExp(exerciseLogs.exerciseId)),
    ])
      ..addColumns([exercises.name, last])
      ..groupBy([exercises.name])
      ..orderBy([OrderingTerm.desc(last)])
      ..limit(limit);
    return [for (final row in await query.get()) row.read(exercises.name)!];
  }

  /// The most recent non-empty note left on [name] (by workout start time),
  /// shown greyed out as a reminder when logging it again.
  Future<String?> latestNoteForExercise(String name) async {
    final id = await resolveExerciseId(name);
    final query = select(exerciseLogs).join([
      innerJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
    ])
      ..where(_logsFor(id, name) & exerciseLogs.notes.isNotNull() & exerciseLogs.notes.trim().equals('').not())
      ..orderBy([OrderingTerm.desc(workouts.startTime)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.readTable(exerciseLogs).notes?.trim();
  }

  Stream<List<ExerciseLogWithWorkout>> watchLogsWithWorkoutForExercise(String name) async* {
    final id = await resolveExerciseId(name);
    final query = select(exerciseLogs).join([
      innerJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
    ]);
    query.where(_logsFor(id, name));
    query.orderBy([OrderingTerm.desc(workouts.startTime)]);

    yield* query.watch().map((rows) {
      return rows.map((row) {
        return ExerciseLogWithWorkout(
          log: row.readTable(exerciseLogs),
          workout: row.readTable(workouts),
        );
      }).toList();
    });
  }

  Stream<List<LogWithWorkoutAndExercise>> watchAllLogsWithWorkoutAndExercise() {
    final query = select(exerciseLogs).join([
      innerJoin(workouts, workouts.id.equalsExp(exerciseLogs.workoutId)),
      leftOuterJoin(exercises, exercises.id.equalsExp(exerciseLogs.exerciseId)),
      leftOuterJoin(exerciseMuscleGroups, exerciseMuscleGroups.exerciseId.equalsExp(exercises.id)),
      leftOuterJoin(muscleGroups, muscleGroups.id.equalsExp(exerciseMuscleGroups.muscleGroupId)),
    ])
      ..orderBy([OrderingTerm.asc(exerciseLogs.id), ..._muscleOrder]);

    return query.watch().map((rows) {
      // One row per set and muscle; fold them back into one item per set.
      final items = <int, LogWithWorkoutAndExercise>{};
      for (final row in rows) {
        final muscle = row.read(muscleGroups.name);
        final known = items[row.read(exerciseLogs.id)!];
        if (known != null) {
          if (muscle != null) known.muscles.add(muscle);
          continue;
        }
        final log = row.readTable(exerciseLogs);
        final workout = row.readTable(workouts);
        final exerciseRow = row.readTableOrNull(exercises);
        final exercise = exerciseRow ?? Exercise(
          id: '',
          name: log.exerciseName,
          category: 'Other',
          lastLog: '',
          isDeleted: true,
          isTracked: false,
        );
        items[log.id] = LogWithWorkoutAndExercise(
          log: log,
          workout: workout,
          exercise: exercise,
          muscles: [?muscle],
        );
      }
      return items.values.toList();
    });
  }

  // Routine queries
  Stream<List<RoutineWithExercises>> watchAllRoutinesWithExercises() {
    final query = select(routines).join([
      leftOuterJoin(routineExercises, routineExercises.routineId.equalsExp(routines.id)),
    ]);

    return query.watch().map((rows) {
      final map = <Routine, List<RoutineExercise>>{};
      for (final row in rows) {
        final routine = row.readTable(routines);
        final exercise = row.readTableOrNull(routineExercises);

        final list = map.putIfAbsent(routine, () => []);
        if (exercise != null) {
          list.add(exercise);
        }
      }

      return map.entries.map((entry) {
        final exercisesList = entry.value..sort((a, b) => a.exerciseOrder.compareTo(b.exerciseOrder));
        return RoutineWithExercises(
          routine: entry.key,
          exercises: exercisesList,
        );
      }).toList();
    });
  }

  Future<void> insertRoutine(String title, List<Map<String, dynamic>> exercisesList) =>
      insertRoutines([{'title': title, 'exercises': exercisesList}]);

  /// Adds routines (maps as in `readyMadeRoutines`), all or nothing, and
  /// returns their ids.
  Future<List<String>> insertRoutines(List<Map<String, dynamic>> added) => transaction(() async {
        // The time, or the next free number: two can be added in a millisecond.
        final taken = {for (final r in await select(routines).get()) r.id};
        var id = DateTime.now().millisecondsSinceEpoch;
        final ids = <String>[];
        while (ids.length < added.length) {
          if (taken.add('$id')) ids.add('$id');
          id++;
        }
        for (final (i, routine) in added.indexed) {
          await into(routines).insert(RoutinesCompanion.insert(id: ids[i], title: routine['title'] as String));
          await _insertRoutineExercises(ids[i], routine['exercises'] as List<Map<String, dynamic>>);
        }
        return ids;
      });

  /// Replaces a routine's title and exercises, all or nothing.
  Future<void> updateRoutine(String routineId, String title, List<Map<String, dynamic>> exercisesList) async {
    await transaction(() async {
      await (update(routines)..where((t) => t.id.equals(routineId))).write(RoutinesCompanion(title: Value(title)));
      await (delete(routineExercises)..where((t) => t.routineId.equals(routineId))).go();
      await _insertRoutineExercises(routineId, exercisesList);
    });
  }

  Future<void> _insertRoutineExercises(String routineId, List<Map<String, dynamic>> exercisesList) async {
    for (int i = 0; i < exercisesList.length; i++) {
      final exercise = exercisesList[i];
      await into(routineExercises).insert(RoutineExercisesCompanion.insert(
        routineId: routineId,
        exerciseName: exercise['name'] as String,
        category: exercise['category'] as String,
        exerciseType: Value(exercise['exerciseType'] as String?),
        trackingType: Value(exercise['trackingType'] as String?),
        exerciseOrder: i,
        sets: Value(exercise['sets'] as String?),
      ));
    }
  }

  /// Puts back what [deleteRoutine] removed, unchanged and in its old place.
  Future<void> restoreRoutine(RoutineWithExercises routine) async {
    await transaction(() async {
      await into(routines).insert(routine.routine);
      await batch((b) => b.insertAll(routineExercises, routine.exercises));
    });
  }

  Future<void> deleteRoutine(String routineId) async {
    await transaction(() async {
      await (delete(routineExercises)..where((t) => t.routineId.equals(routineId))).go();
      await (delete(routines)..where((t) => t.id.equals(routineId))).go();
    });
  }
}

class ExerciseLogWithWorkout {
  final ExerciseLog log;
  final Workout workout;

  ExerciseLogWithWorkout({required this.log, required this.workout});
}

class WorkoutWithLogs {
  final Workout workout;
  final List<ExerciseLog> logs;

  WorkoutWithLogs({required this.workout, required this.logs});

  /// Exercise names in the order they were logged.
  List<String> get exerciseNames => {for (final l in logs) l.exerciseName}.toList();

  /// Sets grouped by exercise, keeping logged order.
  Map<String, List<ExerciseLog>> get logsByExercise {
    final map = <String, List<ExerciseLog>>{};
    for (final l in logs) {
      map.putIfAbsent(l.exerciseName, () => []).add(l);
    }
    return map;
  }
}

class MuscleTarget {
  final MuscleGroup muscle;
  final int role;

  MuscleTarget({required this.muscle, required this.role});
}

class LogWithWorkoutAndExercise {
  final ExerciseLog log;
  final Workout workout;
  final Exercise exercise;

  /// What the exercise trains, main muscle first. Empty when unknown.
  final List<String> muscles;

  LogWithWorkoutAndExercise({
    required this.log,
    required this.workout,
    required this.exercise,
    this.muscles = const [],
  });
}

/// See [AppDatabase.watchListedExercises].
typedef ListedExercise = ({Exercise exercise, List<String> muscles, DateTime? last});

/// Exercises the user made, as opposed to ones from the catalog.
bool isCustomExerciseId(String id) => id.startsWith('custom_');

// THIS FUNCTION MUST BE OUTSIDE THE CLASS
QueryExecutor _openConnection() {
  return SqfliteQueryExecutor.inDatabaseFolder(path: 'db.sqlite');
}