import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/recently_deleted_screen.dart';

void main() {
  testWidgets('bring back with Undo; for good asks, and keeps history', (tester) async {
    late AppDatabase db;
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2024, 9, 3)));
      for (final (id, name, isDeleted) in [('a', 'Hack Squat', true), ('custom_1', 'My Press', true), ('c', 'Squat', false), ('d', 'Ab Wheel', true)]) {
        await db.addExerciseWithMuscles(
          ExercisesCompanion.insert(id: id, name: name, category: 'Quads', lastLog: '', isDeleted: Value(isDeleted)),
          ['Quads', 'Glutes'],
        );
        if (id == 'd') continue;
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: 'w', exerciseId: Value(id), exerciseName: name, setNumber: 1, weight: 1, reps: 1,
        ));
      }
    });
    Future<void> settle() async {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await settle();
    }

    Future<List<Exercise>> rows() async => (await tester.runAsync(() => db.select(db.exercises).get()))!;

    await tester.pumpWidget(const MaterialApp(home: RecentlyDeletedScreen()));
    await settle();
    final shown = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList();
    expect(shown.where(const ['Hack Squat', 'My Press', 'Ab Wheel', 'Squat'].contains), ['Hack Squat', 'My Press', 'Ab Wheel']);
    expect(find.text('Last done Sep 3, 2024'), findsNWidgets(2));
    expect(find.text('Yours · Quads, Glutes'), findsOneWidget);

    await tap(find.bySemanticsLabel('Bring back Hack Squat'));
    expect(find.text('Hack Squat'), findsNothing);
    await tap(find.text('Undo'));
    expect(find.text('Hack Squat'), findsOneWidget);

    await tap(find.bySemanticsLabel('Delete Hack Squat for good'));
    expect(find.textContaining('“Hack Squat (Deleted)”'), findsOneWidget);
    await tap(find.text('Keep it'));
    expect(await rows(), hasLength(4));
    await tap(find.bySemanticsLabel('Delete Hack Squat for good'));
    await tap(find.text('Delete for good'));
    await tap(find.bySemanticsLabel('Delete My Press for good'));
    expect(find.textContaining('keep its name'), findsOneWidget);
    await tap(find.text('Delete for good'));
    await tap(find.bySemanticsLabel('Delete Ab Wheel for good'));
    await tap(find.text('Delete for good'));
    expect(find.text('Nothing here'), findsOneWidget);

    final logs = (await tester.runAsync(() => db.select(db.exerciseLogs).get()))!;
    expect(logs.map((l) => l.exerciseName), ['Hack Squat (Deleted)', 'My Press', 'Squat']);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  });
}
