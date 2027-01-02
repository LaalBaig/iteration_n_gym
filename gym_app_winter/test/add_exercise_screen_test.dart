import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  List<CatalogExercise>? result;
  String? customName;
  final manager = WorkoutManager();

  Future<void> wait(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await wait(tester);
  }

  Future<void> open(WidgetTester tester, ExercisePick pick, {Future<void> Function()? seed}) async {
    result = null;
    customName = null;
    rootBundle.clear(); // what one test loaded doesn't arrive in the next
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      await seed?.call();
    });
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await context.push<List<CatalogExercise>>('/add'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(path: '/add', builder: (_, _) => AddExerciseScreen(pick: pick)),
      GoRoute(
        path: '/custom',
        builder: (context, state) {
          customName = state.uri.queryParameters['name'];
          return Scaffold(
            body: TextButton(
              onPressed: () => context.pop(CatalogExercise(id: 'custom_2', name: 'Mine', category: 'Chest', muscles: const ['Chest'])),
              child: const Text('create it'),
            ),
          );
        },
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tap(tester, find.text('open'));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
  }

  Future<List<Exercise>> rows(WidgetTester tester) async => (await tester.runAsync(() => db.select(db.exercises).get()))!;

  Future<void> addOwn({bool deleted = false}) => db.addExerciseWithMuscles(
        ExercisesCompanion.insert(id: 'custom_1', name: 'Hip Thing', category: 'Glutes', lastLog: '', isDeleted: Value(deleted)),
        ['Glutes'],
      );

  Finder row(String name) => find.bySemanticsLabel(RegExp('^$name, '));

  test('groups: a main muscle belongs to its group, the rest is Other', () {
    CatalogExercise e(String name, String category, [List<String> muscles = const []]) =>
        CatalogExercise(id: name, name: name, category: category, muscles: muscles);
    final all = [e('A', 'Lats'), e('B', 'Custom', ['Cardio']), e('C', 'Custom'), e('D', 'Arms', ['Biceps']), e('E', 'Full Body')];
    expect(groupExercises(all).keys, ['Arms', 'Back', 'Cardio', 'Full Body', 'Other']);
    expect(groupExercises(all, query: 'bic').values.single.single.name, 'D');
    expect(groupExercises(all, group: 'Back').values.single.single.name, 'A');
    expect(groupExercises(all, group: 'Back', query: 'bic'), isEmpty);
  });

  testWidgets('several at once, in the order they were picked; taken ones do not react', (tester) async {
    await open(tester, const ExercisePick(PickFor.routine, taken: {'Bench Press'}));
    await search(tester, 'bench press');
    expect(find.text('Already in this routine'), findsOneWidget);
    await tap(tester, find.text('Bench Press'));
    expect(find.textContaining('Add 1'), findsNothing);

    await tap(tester, row('Incline Bench Press'));
    await search(tester, 'rhomboids'); // a muscle
    await tap(tester, row('Barbell Row'));
    await tap(tester, row('Barbell Row')); // off again
    expect(find.text('Add 1 exercise'), findsOneWidget);
    await search(tester, 'plank');
    await tap(tester, row('Plank').first);
    await tap(tester, find.text('Add 2 exercises'));
    expect(result!.map((e) => e.name), ['Incline Bench Press', 'Plank']);
    expect(await rows(tester), isEmpty); // a routine writes nothing
    await close(tester);
  });

  testWidgets('used recently, and one muscle group', (tester) async {
    await open(tester, const ExercisePick(PickFor.routine), seed: () async {
      await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2026, 5, 1)));
      await db.addExercise(ExercisesCompanion.insert(id: '1700_1', name: 'Bench Press', category: 'Chest', lastLog: '')); // id as from a routine
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: 'w', exerciseId: const Value('1700_1'), exerciseName: 'Bench Press', setNumber: 1, weight: 60, reps: 5,
      ));
    });
    expect(find.text('Used recently'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    await tap(tester, find.text('All muscles'));
    await tap(tester, find.bySemanticsLabel(RegExp(r'^Core, \d+ exercises')));
    expect(find.text('Used recently'), findsNothing);
    expect(find.text('Bench Press'), findsNothing);
    expect(row('Plank'), findsOneWidget);
    await close(tester);
  });

  testWidgets('replace takes one tap and starts with the same muscles', (tester) async {
    await open(tester, const ExercisePick(PickFor.routine, taken: {'Bench Press'}, replaces: (name: 'Bench Press', category: 'Chest')));
    expect(find.text('Replace exercise'), findsOneWidget);
    expect(find.text('Arms'), findsNothing);
    await tap(tester, row('Incline Bench Press'));
    expect(result!.single.name, 'Incline Bench Press');
    await close(tester);
  });

  testWidgets('a name that is not in the list can be created', (tester) async {
    await open(tester, const ExercisePick(PickFor.routine));
    await search(tester, 'Zercher & Co');
    await tap(tester, find.text('Create “Zercher & Co”'));
    expect(customName, 'Zercher & Co');
    await tap(tester, find.text('create it'));
    expect(result!.single.name, 'Mine');
    await close(tester);
  });

  testWidgets('Exercises tab: adds rows, and asks about a deleted one before anything changes', (tester) async {
    await open(tester, const ExercisePick(PickFor.exercises), seed: () => db.addExercise(ExercisesCompanion.insert(
          id: 'ex_bench_press', name: 'Bench Press', category: 'Chest', lastLog: '', isDeleted: const Value(true),
        )));
    await search(tester, 'plank');
    await tap(tester, row('Plank').first);
    await search(tester, 'bench press');
    await tap(tester, row('Bench Press'));
    await tap(tester, find.text('Add 2 exercises'));
    expect(find.text('You deleted Bench Press recently'), findsOneWidget);

    await tester.tapAt(const Offset(200, 20)); // away: nothing happens, the choice stays
    await wait(tester);
    expect(result, isNull);
    expect((await rows(tester)).single.isDeleted, isTrue);

    await tap(tester, find.text('Add 2 exercises'));
    await tap(tester, find.text('Bring back with history'));
    expect(result, hasLength(2));
    expect({for (final e in await rows(tester)) e.name: e.isDeleted}, {'Bench Press': false, 'Plank': false});
    await close(tester);
  });

  testWidgets('a workout keeps the change until it is saved', (tester) async {
    manager.startWorkout();
    await open(tester, const ExercisePick(PickFor.workout), seed: () => db.addExercise(ExercisesCompanion.insert(
          id: 'ex_bench_press', name: 'Bench Press', category: 'Chest', lastLog: '', isDeleted: const Value(true),
        )));
    await search(tester, 'bench press');
    await tap(tester, row('Bench Press'));
    await tap(tester, find.text('Add 1 exercise'));
    expect(find.textContaining('Nothing changes until you log a set.'), findsOneWidget);
    await tap(tester, find.text('Start new'));
    expect(manager.pendingCatalogEntryFor('Bench Press')!.kind, PendingCatalogKind.recreate);
    expect((await rows(tester)).single.isDeleted, isTrue);
    await tester.runAsync(manager.discardWorkout);
    await close(tester);
  });

  testWidgets('an own exercise: to Recently deleted with Undo, for good only after a question', (tester) async {
    await open(tester, const ExercisePick(PickFor.routine), seed: addOwn);
    await search(tester, 'hip thing');
    expect(find.text('Yours · Glutes'), findsOneWidget);
    await tap(tester, row('Hip Thing'));
    await tap(tester, find.bySemanticsLabel('Hip Thing options'));
    await tap(tester, find.text('Move to Recently deleted'));
    expect((await rows(tester)).single.isDeleted, isTrue);
    expect(find.textContaining('Add 1'), findsNothing); // no longer picked
    await tap(tester, find.text('Undo'));
    expect((await rows(tester)).single.isDeleted, isFalse);

    await tap(tester, find.bySemanticsLabel('Hip Thing options'));
    await tap(tester, find.text('Delete for good'));
    await tap(tester, find.text('Keep exercise'));
    expect(await rows(tester), hasLength(1));
    await tap(tester, find.bySemanticsLabel('Hip Thing options'));
    await tap(tester, find.text('Delete for good'));
    await tap(tester, find.text('Delete for good'));
    expect(await rows(tester), isEmpty);
    await close(tester);
  });

  for (final (answer, oldSets, newSets) in [('Bring back with history', 'Bench Press', 2), ('Start new', 'Bench Press (Deleted)', 1)]) {
    testWidgets('a deleted exercise that came from a routine: $answer', (tester) async {
      await open(tester, const ExercisePick(PickFor.workout), seed: () async {
        manager.startWorkout();
        await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2026, 5, 1)));
        await db.addExercise(ExercisesCompanion.insert(
          id: '1700_1', name: 'Bench Press', category: 'Chest', lastLog: '', isDeleted: const Value(true),
        ));
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: 'w', exerciseId: const Value('1700_1'), exerciseName: 'Bench Press', setNumber: 1, weight: 60, reps: 5,
        ));
      });
      await search(tester, 'bench press');
      await tap(tester, row('Bench Press'));
      await tap(tester, find.text('Add 1 exercise'));
      await tap(tester, find.text(answer));
      final e = result!.single;
      await tester.runAsync(() async {
        manager.addExercise(model.Exercise(id: e.id, name: e.name, category: e.category, lastLog: ''));
        manager.addLogsForExercise(e.name, [{'weight': 70, 'reps': 5, 'isCompleted': 1}]);
        await manager.finishWorkout();
      });
      final stored = (await rows(tester)).single; // never a second row
      expect((stored.name, stored.isDeleted), ('Bench Press', false));
      final logs = (await tester.runAsync(() => db.select(db.exerciseLogs).get()))!;
      expect(logs.firstWhere((l) => l.workoutId == 'w').exerciseName, oldSets);
      expect(logs.where((l) => l.exerciseId == stored.id), hasLength(newSets));
      await close(tester);
    });
  }

  testWidgets('adding an exercise you have from a routine makes no second row', (tester) async {
    await open(tester, const ExercisePick(PickFor.workout), seed: () async {
      manager.startWorkout();
      await db.addExercise(ExercisesCompanion.insert(id: '1700_1', name: 'Bench Press', category: 'Chest', lastLog: ''));
    });
    await search(tester, 'bench press');
    await tap(tester, row('Bench Press'));
    await tap(tester, find.text('Add 1 exercise'));
    expect(result, hasLength(1));
    expect(manager.pendingCatalogEntryFor('Bench Press'), isNull);
    await tester.runAsync(manager.discardWorkout);
    await close(tester);
  });
}
