import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/screens/create_routine_screen.dart';

void main() {
  late AppDatabase db;

  Future<List<RoutineWithExercises>> routines(WidgetTester tester) async =>
      (await tester.runAsync(() => db.watchAllRoutinesWithExercises().first))!;

  /// What the page to add exercises gives back, and what it was opened with.
  var toPick = <CatalogExercise>[];
  ExercisePick? asked;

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
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(onPressed: () => context.push('/routine'), child: const Text('open')),
        ),
      ),
      GoRoute(path: '/routine', builder: (_, _) => CreateRoutineScreen(routine: routine)),
      GoRoute(
        path: '/add_exercise',
        builder: (context, state) {
          asked = state.extra as ExercisePick;
          return Scaffold(body: TextButton(onPressed: () => context.pop(toPick), child: const Text('pick')));
        },
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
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
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Legs'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Cancel')); // asks too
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
    await tester.tap(find.text('Save routine').last);
    await tester.pumpAndSettle();
    expect(screen, findsOneWidget);
    expect(find.text('Add an exercise first'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('editing a routine shows its values and saves the changes', (tester) async {
    await open(tester, edit: true);
    expect(find.text('Edit routine'), findsOneWidget);
    expect(find.text('Upper A'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Upper B');
    await tester.enterText(find.byType(TextField).at(1), '62.5');
    await tester.pump();
    await systemBack(tester);
    await tester.tap(find.text('Save routine').last);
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
    await tester.ensureVisible(find.text('Add set').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add set').last);
    await tester.pumpAndSettle();
    expect(find.text('0:45'), findsNWidgets(2));
    await tester.tap(find.text('Save routine'));
    await settleSave(tester);
    final sets = jsonDecode((await routines(tester)).single.exercises.last.sets!) as List;
    expect(sets.map((s) => s['time']), [45, 45]);
    await teardown(tester);
  });

  CatalogExercise choice(String name, {String category = 'Chest', String? trackingType}) =>
      CatalogExercise(id: name, name: name, category: category, muscles: const [], trackingType: trackingType);

  Future<void> pick(WidgetTester tester, List<CatalogExercise> choices, Finder from) async {
    toPick = choices;
    await tester.ensureVisible(from);
    await tester.pumpAndSettle();
    await tester.tap(from);
    await tester.pumpAndSettle();
    await tester.tap(find.text('pick'));
    await settleSave(tester);
    await tester.pumpAndSettle();
  }

  Finder optionsOf(String name) => find.bySemanticsLabel('$name options');

  testWidgets('added exercises start with the sets of the last time', (tester) async {
    await open(tester);
    await tester.runAsync(() async {
      // Entered out of order: the date counts, not the row.
      for (final (id, day, weight) in [('new', 20, 80.0), ('old', 10, 70.0)]) {
        await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: DateTime(2026, 1, day)));
        for (var i = 1; i <= 2; i++) {
          await db.insertExerciseLog(ExerciseLogsCompanion.insert(
            workoutId: id, exerciseName: 'Bench Press', setNumber: i, weight: weight, reps: 9 - i,
          ));
        }
      }
    });
    await pick(tester, [choice('Bench Press'), choice('Dips')], find.text('Add exercises'));
    expect(find.textContaining('Filled from your last time, Jan 20'), findsOneWidget);
    expect(find.text('80'), findsNWidgets(2));

    // Without a name nothing is saved, and it says why.
    await tester.tap(find.text('Save routine'));
    await tester.pumpAndSettle();
    expect(find.text('Give the routine a name first'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Push');
    tester.testTextInput.hide();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save routine'));
    await settleSave(tester);

    final saved = (await routines(tester)).single;
    expect(saved.exercises.map((e) => e.exerciseName), ['Bench Press', 'Dips']);
    final sets = jsonDecode(saved.exercises.first.sets!) as List;
    expect([for (final s in sets) (s['weight'], s['reps'], s['isCompleted'])], [(80, 8, 0), (80, 7, 0)]);
    await teardown(tester);
  });

  testWidgets('replace keeps the sets of the same type, and knows what is taken', (tester) async {
    await open(tester, edit: true);
    await tester.tap(optionsOf('Bench Press'));
    await tester.pumpAndSettle();
    await pick(tester, [choice('Incline Press')], find.text('Replace exercise'));
    expect(asked!.replaces!.name, 'Bench Press');
    expect(asked!.taken, {'Bench Press', 'Plank'});
    expect(find.text('Incline Press'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);

    await tester.tap(optionsOf('Incline Press'));
    await tester.pumpAndSettle();
    await pick(tester, [choice('Wall Sit', trackingType: 'Time Based')], find.text('Replace exercise'));
    expect(find.text('60'), findsNothing);
    expect(find.text('0:45'), findsOneWidget); // only Plank's
    await teardown(tester);
  });

  testWidgets('remove can be undone, and the order changes in a list', (tester) async {
    await open(tester, edit: true);
    await tester.tap(optionsOf('Bench Press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove exercise'));
    await tester.pumpAndSettle();
    expect(find.text('Bench Press'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('60'), findsOneWidget);

    await tester.tap(optionsOf('Bench Press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reorder exercises'));
    await tester.pumpAndSettle();
    final handle = await tester.startGesture(tester.getCenter(find.byIcon(Icons.drag_handle_rounded).first));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 8; i++) {
      await handle.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await handle.up();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save routine'));
    await settleSave(tester);
    expect((await routines(tester)).single.exercises.map((e) => e.exerciseName), ['Plank', 'Bench Press']);
    await teardown(tester);
  });
}
