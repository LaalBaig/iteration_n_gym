import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/export_history_screen.dart';
import 'package:gym_app_winter/services/export_service.dart';

void main() {
  late AppDatabase db;

  Future<void> open(WidgetTester tester, {bool isEmpty = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    DatabaseService().db = db;
    await tester.runAsync(() async {
      if (isEmpty) return;
      for (final (id, day) in [('b', DateTime(2026, 6, 2)), ('a', DateTime(2026, 5, 1))]) {
        await db.into(db.workouts).insert(WorkoutsCompanion.insert(id: id, startTime: day));
        // Squat was first; the sets of a second exercise have the same numbers.
        for (final (name, sets) in [('Squat', 2), ('Bench Press', 1)]) {
          for (var i = 1; i <= sets; i++) {
            await db.insertExerciseLog(ExerciseLogsCompanion.insert(
              workoutId: id, exerciseName: name, setNumber: i, weight: 60, reps: 5,
            ));
          }
        }
      }
    });
    await tester.pumpWidget(const MaterialApp(home: ExportHistoryScreen()));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  testWidgets('the button says what the file holds', (tester) async {
    await open(tester);
    expect(find.text('2 workouts since May 2026'), findsOneWidget);
    expect(find.text('Export 2 workouts'), findsOneWidget);

    await tester.tap(find.text('One exercise'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Bench Press')).dy, lessThan(tester.getTopLeft(find.text('Squat')).dy));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No exercise of yours has this name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'squ');
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsNothing);
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();
    expect(find.text('Squat · 4 sets'), findsOneWidget);
    expect(find.text('Export 4 sets'), findsOneWidget);
    await tester.tap(find.text('All workouts'));
    await tester.pumpAndSettle();
    expect(find.text('Export 2 workouts'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a failure is told, and the button works again', (tester) async {
    await open(tester);
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(paths, (_) => throw PlatformException(code: 'x'));
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(paths, null));
    await tester.tap(find.text('Export 2 workouts'));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The file could not be made. Try again.'), findsOneWidget);
    expect(find.text('Export 2 workouts'), findsOneWidget);
    await close(tester);
  });

  testWidgets('nothing to export', (tester) async {
    await open(tester, isEmpty: true);
    expect(find.text('Nothing to export yet'), findsOneWidget);
    expect(find.textContaining('Export '), findsNothing);
    await close(tester);
  });

  testWidgets('the file keeps the sets of an exercise together, in the order done', (tester) async {
    await open(tester);
    final logs = (await tester.runAsync(() => db.watchAllLogsWithWorkoutAndExercise().first))!;
    final rows = Csv().decode(ExportService.buildCsv(logs, null)).skip(1);
    expect([for (final r in rows) '${r[0]} ${r[4]} ${r[6]}'], [
      for (final w in ['a', 'b']) ...['$w Squat 1', '$w Squat 2', '$w Bench Press 1'],
    ]);
    final json = jsonDecode(ExportService.buildJson(logs, 'Squat')) as Map<String, dynamic>;
    expect([for (final w in json['workouts']) (w['exercises'] as List).single['sets'].length], [2, 2]);
    await close(tester);
  });
}
