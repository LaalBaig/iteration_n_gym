import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/custom_exercise_screen.dart';
import 'package:gym_app_winter/screens/exercise_page.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/widgets/body_figure.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final manager = WorkoutManager();
  late AppDatabase db;
  CatalogExercise? result;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {String name = '', bool forWorkout = false, Future<void> Function()? seed}) async {
    result = null;
    rootBundle.clear();
    tester.view.physicalSize = const Size(800, 1600);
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
          body: Column(children: [
            TextButton(onPressed: () async => result = await context.push<CatalogExercise>('/new'), child: const Text('open')),
            TextButton(onPressed: () => context.push('/page'), child: const Text('page')),
          ]),
        ),
      ),
      GoRoute(path: '/new', builder: (_, _) => CustomExerciseScreen(initialName: name, isForWorkout: forWorkout)),
      GoRoute(path: '/page', builder: (_, _) => const ExercisePage(exerciseName: 'Hip Thing')),
      GoRoute(path: '/custom', builder: (_, state) => CustomExerciseScreen(exercise: state.extra as Exercise?)),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tap(tester, find.text('open'));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  Future<void> chooseMain(WidgetTester tester, String muscle) async {
    await tap(tester, find.text('Main muscle'));
    await tap(tester, find.text(muscle));
  }

  Future<List<Exercise>> rows(WidgetTester tester) async => (await tester.runAsync(() => db.select(db.exercises).get()))!;

  Future<void> deleted({bool isDeleted = true}) => db.addExerciseWithMuscles(
        ExercisesCompanion.insert(id: 'custom_1', name: 'Hip Thing', category: 'Glutes', lastLog: '', isDeleted: Value(isDeleted)),
        ['Glutes'],
      );

  testWidgets('create: name, main muscle and the others', (tester) async {
    await open(tester);
    await tap(tester, find.text('Create exercise'));
    expect(find.text('Give the exercise a name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Zercher Squat');
    await tester.pumpAndSettle();
    expect(find.text('Give the exercise a name.'), findsNothing);
    expect(find.byType(BodyFigure), findsNothing);
    await tap(tester, find.text('Create exercise'));
    expect(find.text('Choose the main muscle first'), findsOneWidget);
    expect(await rows(tester), isEmpty);

    // The others can come first; the main one is still the main one.
    await tap(tester, find.text('Also trains'));
    await tap(tester, find.text('Core'));
    await tap(tester, find.text('Quads'));
    await tap(tester, find.text('Done'));
    await chooseMain(tester, 'Quads'); // moves it
    expect(find.bySemanticsLabel('Main muscle: Quads, change'), findsOneWidget);
    expect(find.bySemanticsLabel('Also trains: Core, change'), findsOneWidget);
    expect(find.byType(BodyFigure), findsOneWidget);
    await tap(tester, find.text('Also trains'));
    expect(find.text('Hamstrings'), findsOneWidget);
    expect(find.text('Quads'), findsOneWidget); // only in the row behind the sheet
    await tap(tester, find.text('Done'));

    await tap(tester, find.text('Reps only'));
    await tap(tester, find.text('Create exercise'));
    expect((result!.name, result!.exerciseType, result!.trackingType), ('Zercher Squat', 'Bodyweight', 'Weight based'));
    final row = (await rows(tester)).single;
    expect((row.category, row.exerciseType), ('Quads', 'Bodyweight'));
    final muscles = (await tester.runAsync(() => db.getMusclesForExercise(row.id)))!;
    expect(muscles.map((m) => m.muscle.name), ['Quads', 'Core']);
    await close(tester);
  });

  testWidgets('a deleted name can be brought back; a taken one says so', (tester) async {
    await open(tester, name: 'hip thing', seed: deleted);
    await chooseMain(tester, 'Quads');
    await tap(tester, find.text('Create exercise'));
    expect(find.text('You deleted “Hip Thing” recently.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bench press');
    await tester.pumpAndSettle();
    expect(find.text('Bring it back'), findsNothing);
    await tap(tester, find.text('Create exercise'));
    expect(find.text('“bench press” is already in the app. Use it, or choose another name.'), findsOneWidget);
    expect(find.text('Bring it back'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Hip Thing');
    await tap(tester, find.text('Create exercise'));
    await tap(tester, find.text('Bring it back'));
    expect(result!.id, 'custom_1');
    expect(result!.muscles, ['Glutes']);
    expect((await rows(tester)).single.isDeleted, isFalse);
    await close(tester);
  });

  testWidgets('asks before it throws changes away, and not without changes', (tester) async {
    await open(tester, name: 'Zercher Squat');
    await tap(tester, find.bySemanticsLabel('Cancel'));
    expect(find.text('open'), findsOneWidget);

    await tap(tester, find.text('open'));
    await chooseMain(tester, 'Quads');
    await tap(tester, find.bySemanticsLabel('Cancel'));
    expect(find.text('Save this exercise?'), findsOneWidget);
    await tap(tester, find.text('Keep editing'));
    expect(find.text('New exercise'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Cancel'));
    await tap(tester, find.text('Discard'));
    expect(find.text('open'), findsOneWidget);
    expect(result, isNull);

    await tap(tester, find.text('open'));
    await chooseMain(tester, 'Quads');
    await tap(tester, find.bySemanticsLabel('Cancel'));
    await tap(tester, find.text('Create exercise').last);
    expect(result!.name, 'Zercher Squat');
    await close(tester);
  });

  testWidgets('delete from the edit page leaves the exercise, with Undo', (tester) async {
    await open(tester, seed: () => deleted(isDeleted: false));
    await tap(tester, find.bySemanticsLabel('Cancel'));
    await tap(tester, find.text('page'));
    await tap(tester, find.bySemanticsLabel('Edit exercise'));
    await tap(tester, find.text('Delete exercise'));
    expect(find.text('open'), findsOneWidget);
    expect((await rows(tester)).single.isDeleted, isTrue);
    await tap(tester, find.text('Undo'));
    expect((await rows(tester)).single.isDeleted, isFalse);
    await close(tester);
  });

  // Made in the Exercises tab or for a routine while a workout runs, it was
  // once deleted for good when the workout ended without it.
  for (final forWorkout in [true, false]) {
    testWidgets('made ${forWorkout ? 'for' : 'next to'} a workout that ends without it', (tester) async {
      await open(tester, name: 'Zercher Squat', forWorkout: forWorkout, seed: () async => manager.startWorkout());
      await chooseMain(tester, 'Quads');
      await tap(tester, find.text('Create exercise'));
      expect(result, isNotNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.runAsync(manager.discardWorkout);
      expect(await rows(tester), hasLength(forWorkout ? 0 : 1));
      await close(tester);
    });
  }
}
