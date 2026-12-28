import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/create_routine_screen.dart';

void main() {
  late AppDatabase db;

  Future<List<RoutineWithExercises>> routines(WidgetTester tester) async =>
      (await tester.runAsync(() => db.watchAllRoutinesWithExercises().first))!;

  /// Opens the screen from a page underneath, so leaving it is visible.
  Future<void> open(WidgetTester tester, {bool edit = false}) async {
    await tester.runAsync(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      if (!edit) return;
      await db.insertRoutine('Upper A', [
        {
          'name': 'Bench Press',
          'category': 'Chest',
          'sets': jsonEncode([
            {'weight': 60, 'reps': 8, 'isCompleted': 0},
          ]),
        },
        {
          'name': 'Plank',
          'category': 'Core',
          'trackingType': 'Time Based',
          'sets': jsonEncode([
            {'weight': 0, 'reps': 0, 'time': 45, 'isCompleted': 1},
          ]),
        },
      ]);
    });
    final routine = edit ? (await routines(tester)).single : null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CreateRoutineScreen(routine: routine)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// A save runs on the real event loop; let it finish and the page close.
  Future<void> settleSave(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  final screen = find.byType(CreateRoutineScreen);

  testWidgets('back leaves at once when nothing was changed', (tester) async {
    await open(tester);
    await systemBack(tester);
    expect(screen, findsNothing);
    await teardown(tester);

    await open(tester, edit: true);
    await systemBack(tester);
    expect(screen, findsNothing);
    await teardown(tester);
  });

  testWidgets('back asks first: continue editing keeps it all, discard leaves', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, 'Legs');
    await tester.pump();

    await systemBack(tester);
    await tester.tap(find.text('Continue Editing'));
    await tester.pumpAndSettle();
    expect(find.text('Legs'), findsOneWidget);

    await tester.tap(find.text('Cancel')); // asks too
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(screen, findsNothing);
    expect(await routines(tester), isEmpty);
    await teardown(tester);
  });

  testWidgets('saving from the dialog without exercises stays and says why', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, 'Legs');
    await tester.pump();
    await systemBack(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await tester.pumpAndSettle();
    expect(screen, findsOneWidget);
    expect(find.text('Add an exercise first'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('editing a routine shows its values and saves the changes', (tester) async {
    await open(tester, edit: true);
    expect(find.text('Edit Routine'), findsOneWidget);
    expect(find.text('Upper A'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Upper B');
    await tester.enterText(find.byType(TextField).at(1), '62.5');
    await tester.pump();
    await systemBack(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await settleSave(tester);

    expect(screen, findsNothing);
    final saved = (await routines(tester)).single;
    expect(saved.routine.title, 'Upper B');
    expect(saved.exercises.map((e) => e.exerciseName), ['Bench Press', 'Plank']);
    expect(jsonDecode(saved.exercises.first.sets!)[0]['weight'], 62.5);
    expect(jsonDecode(saved.exercises.last.sets!)[0]['time'], 45); // untouched
    expect(saved.exercises.last.trackingType, 'Time Based');
    await teardown(tester);
  });

  testWidgets('Add set copies the duration in a routine', (tester) async {
    await open(tester, edit: true);
    await tester.scrollUntilVisible(find.text('Add set').last, 200, scrollable: find.byType(Scrollable).at(1));
    await tester.tap(find.text('Add set').last);
    await tester.pumpAndSettle();
    expect(find.text('00:45.00'), findsNWidgets(2));
    await tester.tap(find.text('Save'));
    await settleSave(tester);
    final sets = jsonDecode((await routines(tester)).single.exercises.last.sets!) as List;
    expect(sets.map((s) => s['time']), [45, 45]);
    await teardown(tester);
  });
}
