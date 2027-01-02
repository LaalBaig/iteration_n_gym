// ignore_for_file: invalid_use_of_visible_for_testing_member
// Draws screens with the real fonts and a real database, for looking at a
// design without tapping through the app:
//   SHOT_DB=/path/db.sqlite SHOT_OUT=/path/dir flutter test tool/screenshots.dart
// The database is opened as a copy in memory and is never changed.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/navigation/popup_observer.dart';
import 'package:gym_app_winter/screens/active_workout_screen.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/screens/create_routine_screen.dart';
import 'package:gym_app_winter/screens/custom_exercise_screen.dart';
import 'package:gym_app_winter/screens/exercise_page.dart';
import 'package:gym_app_winter/screens/explore_routines_screen.dart';
import 'package:gym_app_winter/screens/export_history_screen.dart';
import 'package:gym_app_winter/screens/main_screen.dart';
import 'package:gym_app_winter/screens/onboarding_screen.dart';
import 'package:gym_app_winter/screens/recently_deleted_screen.dart';
import 'package:gym_app_winter/screens/save_workout_screen.dart';
import 'package:gym_app_winter/screens/see_all_history_screen.dart';
import 'package:gym_app_winter/screens/workout_detail_screen.dart';
import 'package:gym_app_winter/screens/workout_history_screen.dart';
import 'package:gym_app_winter/screens/workout_summary_screen.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_theme.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _out = Platform.environment['SHOT_OUT']!;
final _source = Platform.environment['SHOT_DB']!;

Future<void> _loadFonts() async {
  Future<ByteData> read(String path) => File(path).readAsBytes().then(ByteData.sublistView);
  final text = FontLoader('DM Sans');
  for (final w in [400, 500, 600, 700, 800]) {
    text.addFont(read('assets/fonts/DMSans-$w.ttf'));
  }
  await text.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shot(
    WidgetTester tester,
    String name, {
    Brightness brightness = Brightness.dark,
    int tab = 0,
    Widget home = const MainScreen(),
    Size size = const Size(390, 844),
    double textScale = 1,
    Future<void> Function(AppDatabase db)? prepare,
    Future<void> Function()? act,
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    ResponsiveHelper.screenWidth = size.width;
    ResponsiveHelper.screenHeight = size.height;
    tester.view.padding = const FakeViewPadding(top: 47 * 2, bottom: 34 * 2);
    tester.view.viewPadding = const FakeViewPadding(top: 47 * 2, bottom: 34 * 2);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'userName': 'Alex', 'userBodyweightKg': 78.0});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final copy = File('$_out/$name.sqlite')..writeAsBytesSync(File(_source).readAsBytesSync());
    final db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase(copy), closeStreamsSynchronously: true));
    DatabaseService().db = db;
    await tester.runAsync(() async => prepare?.call(db));
    MainScreen.activeTabNotifier.value = tab;
    PopupObserver.isOpen.value = false; // the picture before may have ended with a sheet

    final key = GlobalKey();
    Future<void> settle() async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 120)));
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    await tester.runAsync(() => tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorObservers: [PopupObserver()],
            theme: AppTheme.of(brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: Stack(
                children: [child!, const Align(alignment: Alignment.bottomCenter, child: MinimizedWorkoutBar())],
              ),
            ),
            home: home,
          ),
        )));
    await settle();
    await act?.call();
    await settle();
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_out/$name.png').writeAsBytes(png!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      if (WorkoutManager().isActive) await WorkoutManager().discardWorkout();
      await db.close();
    });
    copy.deleteSync();
  }

  for (final b in Brightness.values) {
    for (final (i, tab) in ['workout', 'exercises', 'stats', 'profile'].indexed) {
      testWidgets('$tab ${b.name}', (t) => shot(t, '$tab-${b.name}', brightness: b, tab: i));
    }
  }

  // Stats, on a page tall enough for all of it.
  for (final b in Brightness.values) {
    Future<void> stats(WidgetTester t, String name, List<String> taps, {Size size = const Size(390, 1900), double textScale = 1, String? sql}) =>
        shot(t, 'stats-$name-${b.name}', brightness: b, tab: 2, size: size, textScale: textScale,
            prepare: (db) async => sql == null ? null : db.customStatement(sql), act: () async {
          for (final text in taps) {
            await t.tap(find.text(text));
            await t.pump(const Duration(milliseconds: 400));
            await t.pump(const Duration(milliseconds: 400));
          }
        });
    testWidgets('statistics body ${b.name}', (t) => stats(t, 'body', []));
    testWidgets('statistics balance ${b.name}', (t) => stats(t, 'balance', ['4 weeks', 'Balance', 'Heaviest']));
    testWidgets('statistics time ${b.name}', (t) => stats(t, 'time', ['12 months', 'Over time', 'Heaviest']));
    testWidgets('statistics small ${b.name}', (t) => stats(t, 'small', ['12 months'], size: const Size(320, 1900)));
    testWidgets('statistics large ${b.name}', (t) => stats(t, 'large', ['4 weeks', 'Balance'], textScale: 1.3));
    testWidgets('statistics all ${b.name}', (t) => stats(t, 'all', ['All time']));
    testWidgets('statistics help ${b.name}', (t) => shot(t, 'stats-help-${b.name}', brightness: b, tab: 2,
        act: () async => t.tap(find.byIcon(Icons.help_outline_rounded))));
    const phone = Size(390, 844);
    testWidgets('statistics quiet ${b.name}', (t) => stats(t, 'quiet', [], size: phone,
        sql: "delete from exercise_logs where workout_id in (select id from workouts where start_time > unixepoch('now', '-9 days'))"));
    testWidgets('statistics new ${b.name}', (t) => stats(t, 'new', [], size: phone, sql: 'delete from exercise_logs'));
  }

  void running() {
    final manager = WorkoutManager()..startWorkout();
    manager.addExercise(model.Exercise(id: 'x', name: 'Bench Press', category: 'Chest', lastLog: ''));
    manager.addLogsForExercise('Bench Press', [
      for (var i = 0; i < 4; i++) {'weight': 60, 'reps': 8, 'isCompleted': i < 2 ? 1 : 0},
    ]);
    manager.minimize();
  }

  // Exercise page.
  for (final b in Brightness.values) {
    Future<void> page(WidgetTester t, String name, String exercise, {List<String> taps = const [], Size size = const Size(390, 1600), double textScale = 1, Widget? home, bool minimized = false, bool resting = false, String? sql}) =>
        shot(t, 'exercise-$name-${b.name}', brightness: b, home: home ?? ExercisePage(exerciseName: exercise), size: size, textScale: textScale,
            prepare: (db) async => sql == null ? null : db.customStatement(sql), act: () async {
          if (minimized) running();
          if (resting) RestTimerNotifier().start();
          for (final text in taps) {
            await t.pump();
            await t.tap(find.text(text).last);
            await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
            await t.pump(const Duration(milliseconds: 500));
          }
        }).whenComplete(RestTimerNotifier().cancel);
    const phone = Size(390, 844);
    testWidgets('exercise weighted ${b.name}', (t) => page(t, 'weighted', 'Squat'));
    testWidgets('exercise few ${b.name}', (t) => page(t, 'few', 'Bench Press', taps: ['All time']));
    testWidgets('exercise timed ${b.name}', (t) => page(t, 'timed', 'Plank'));
    testWidgets('exercise new ${b.name}', (t) => page(t, 'new', 'Deadlift', size: phone, sql: "delete from exercise_logs where exercise_name = 'Deadlift'"));
    testWidgets('exercise log ${b.name}', (t) => page(t, 'log', 'Bench Press', taps: ['Log sets'], size: phone));
    testWidgets('exercise resting ${b.name}', (t) => page(t, 'resting', 'Bench Press', taps: ['Log sets'], size: phone, resting: true));
    testWidgets('exercise logtimed ${b.name}', (t) => page(t, 'logtimed', 'Plank', taps: ['Log sets'], size: phone));
    testWidgets('exercise measure ${b.name}', (t) => page(t, 'measure', 'Squat', taps: ['Heaviest set'], size: phone));
    testWidgets('exercise small ${b.name}', (t) => page(t, 'small', 'Bench Press', size: const Size(320, 1400)));
    testWidgets('exercise smalllog ${b.name}', (t) => page(t, 'smalllog', 'Squat', taps: ['Log sets'], size: const Size(320, 568)));
    testWidgets('exercise large ${b.name}', (t) => page(t, 'large', 'Bench Press', textScale: 1.3));
    testWidgets('exercise running ${b.name}', (t) => page(t, 'running', 'Bench Press', size: phone, minimized: true));
    testWidgets('exercise sessions ${b.name}', (t) => page(t, 'sessions', '', home: const SeeAllHistoryScreen(exerciseName: 'Squat'), size: phone));
  }

  // Recently deleted, and the Profile tab.
  for (final b in Brightness.values) {
    Future<void> me(WidgetTester t, String name, {List<Finder> taps = const [], bool isNew = false, bool bar = false, Size size = const Size(390, 844), double textScale = 1, Widget home = const MainScreen(), String? sql}) async {
      if (bar) running();
      DisplayName.value.value = isNew ? '' : 'Alex';
      Bodyweight.kg.value = isNew ? null : 78;
      await shot(t, 'me-$name-${b.name}', brightness: b, tab: 3, home: home, size: size, textScale: textScale,
          prepare: (db) async {
            if (isNew) await db.clearAllHistory();
            if (sql != null) await db.customStatement(sql);
          }, act: () async {
        for (final tap in taps) {
          await t.tap(tap.first);
          await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }
      });
      if (bar) await t.runAsync(WorkoutManager().discardWorkout);
    }

    const small = Size(320, 568);
    testWidgets('me profile ${b.name}', (t) => me(t, 'profile'));
    testWidgets('me new ${b.name}', (t) => me(t, 'new', isNew: true));
    testWidgets('me bar ${b.name}', (t) => me(t, 'bar', bar: true));
    testWidgets('me small ${b.name}', (t) => me(t, 'small', size: small));
    testWidgets('me large ${b.name}', (t) => me(t, 'large', textScale: 1.15));
    testWidgets('me goal ${b.name}', (t) => me(t, 'goal', taps: [find.text('Weekly goal')]));
    testWidgets('me smallgoal ${b.name}', (t) => me(t, 'smallgoal', size: small, taps: [find.text('Weekly goal')]));
    testWidgets('me weight ${b.name}', (t) => me(t, 'weight', taps: [find.text('Body weight')]));
    testWidgets('me first ${b.name}', (t) => me(t, 'first', isNew: true, taps: [find.text('Body weight')]));
    testWidgets('me name ${b.name}', (t) => me(t, 'name', taps: [find.text('Alex')]));
    testWidgets('me clear ${b.name}', (t) => me(t, 'clear', taps: [find.text('Clear all history')]));
    testWidgets('me credits ${b.name}', (t) => me(t, 'credits', taps: [find.text('Credits and licences')]));
    testWidgets('me licences ${b.name}', (t) => me(t, 'licences', taps: [find.text('Credits and licences'), find.text('Software licences')]));

    // Explore routines, export, and onboarding.
    const noRoutines = 'delete from routines';
    const explore = ExploreRoutinesScreen(), export = ExportHistoryScreen(), first = OnboardingScreen();
    for (final (name, size, scale) in [('', const Size(390, 844), 1.0), ('small', small, 1.0), ('large', const Size(390, 844), 1.15)]) {
      testWidgets('last ${name}explore ${b.name}', (t) => me(t, '${name}explore', home: explore, sql: noRoutines, size: size, textScale: scale));
      testWidgets('last ${name}routine ${b.name}', (t) => me(t, '${name}routine', home: explore, sql: noRoutines, size: size, textScale: scale, taps: [find.text('Full Body Beginner')]));
      testWidgets('last ${name}export ${b.name}', (t) => me(t, '${name}export', home: export, size: size, textScale: scale));
      testWidgets('last ${name}choose ${b.name}', (t) => me(t, '${name}choose', home: export, size: size, textScale: scale, taps: [find.text('One exercise')]));
      testWidgets('last ${name}start ${b.name}', (t) => me(t, '${name}start', home: first, size: size, textScale: scale));
      testWidgets('last ${name}kg ${b.name}', (t) => me(t, '${name}kg', home: first, size: size, textScale: scale, taps: [find.text('Skip')]));
      testWidgets('last ${name}days ${b.name}', (t) => me(t, '${name}days', home: first, size: size, textScale: scale, taps: [find.text('Skip'), find.text('Skip')]));
      testWidgets('last ${name}ready ${b.name}', (t) => me(t, '${name}ready', home: first, size: size, textScale: scale, taps: [find.text('Skip'), find.text('Skip'), find.text('Continue')]));
    }
    testWidgets('last added ${b.name}', (t) => me(t, 'added', home: explore, sql: noRoutines, taps: [find.text('Add all 3')]));
    testWidgets('last baradded ${b.name}', (t) => me(t, 'baradded', home: explore, bar: true, sql: noRoutines, taps: [find.text('Add both')]));
    testWidgets('last barexport ${b.name}', (t) => me(t, 'barexport', home: export, bar: true));
    testWidgets('last one ${b.name}', (t) => me(t, 'one', home: export, taps: [find.text('One exercise'), find.text('Bench Press'), find.text('Data (JSON)')]));
    testWidgets('last noexport ${b.name}', (t) => me(t, 'noexport', home: export, isNew: true));
    const gone = "update exercises set is_deleted = 1 where name in ('Deadlift', 'Plank', 'My Cable Press')";
    const deleted = RecentlyDeletedScreen();
    testWidgets('me deleted ${b.name}', (t) => me(t, 'deleted', home: deleted, sql: gone));
    testWidgets('me back ${b.name}', (t) => me(t, 'back', home: deleted, sql: gone, taps: [find.text('Bring back')]));
    testWidgets('me barback ${b.name}', (t) => me(t, 'barback', home: deleted, bar: true, sql: gone, taps: [find.text('Bring back')]));
    testWidgets('me forgood ${b.name}', (t) => me(t, 'forgood', home: deleted, sql: gone, taps: [find.byIcon(Icons.delete_outline_rounded)]));
    testWidgets('me empty ${b.name}', (t) => me(t, 'empty', home: deleted, sql: 'update exercises set is_deleted = 0'));
    testWidgets('me smalldeleted ${b.name}', (t) => me(t, 'smalldeleted', home: deleted, size: small, sql: gone));
  }

  // Exercises tab, and the user's own exercise.
  for (final b in Brightness.values) {
    Future<void> tab(WidgetTester t, String name, {String? sql, String? type, List<Finder> taps = const [], bool bar = false, Size size = const Size(390, 844), double textScale = 1, Future<void> Function()? act}) async {
      if (bar) running();
      await shot(t, 'tab-$name-${b.name}', brightness: b, tab: 1, size: size, textScale: textScale,
          prepare: (db) async {
            if (sql != null) await db.customStatement(sql);
          }, act: () async {
        if (type != null) await t.enterText(find.byType(TextField).first, type);
        t.testTextInput.hide();
        await t.pump();
        for (final tap in taps) {
          await t.tap(tap.first);
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }
        await act?.call();
      });
      if (bar) await t.runAsync(WorkoutManager().discardWorkout);
    }

    testWidgets('tab list ${b.name}', (t) => tab(t, 'list'));
    testWidgets('tab legs ${b.name}', (t) => tab(t, 'legs', taps: [find.text('All muscles'), find.text('Legs')]));
    testWidgets('tab search ${b.name}', (t) => tab(t, 'search', type: 'curl'));
    testWidgets('tab none ${b.name}', (t) => tab(t, 'none', type: 'Zercher Squat'));
    testWidgets('tab empty ${b.name}', (t) => tab(t, 'empty', sql: 'update exercises set is_deleted = 1, is_tracked = 0'));
    testWidgets('tab bar ${b.name}', (t) => tab(t, 'bar', bar: true));
    testWidgets('tab small ${b.name}', (t) => tab(t, 'small', size: const Size(320, 568)));
    testWidgets('tab large ${b.name}', (t) => tab(t, 'large', textScale: 1.3));
    testWidgets('tab swipe ${b.name}', (t) => tab(t, 'swipe', act: () async {
          final finger = await t.startGesture(t.getCenter(find.text('Squat')));
          for (var i = 0; i < 6; i++) {
            await finger.moveBy(const Offset(-20, 0));
            await t.pump(const Duration(milliseconds: 20));
          }
        }));

    Future<void> own(WidgetTester t, String name, {bool edit = false, String initial = 'Zercher Squat', List<Finder> taps = const [], Size size = const Size(390, 844), double textScale = 1, String? sql, bool inWorkout = false}) async {
      Exercise? mine;
      rootBundle.clear();
      await shot(t, 'own-$name-${b.name}', brightness: b, size: size, textScale: textScale,
          prepare: (db) async {
            if (sql != null) await db.customStatement(sql);
            mine = (await db.select(db.exercises).get()).firstWhere((e) => e.name == 'My Cable Press');
            if (inWorkout) {
              WorkoutManager().startWorkout();
              WorkoutManager().addExercise(model.Exercise(id: 'x', name: 'My Cable Press', category: 'Chest', lastLog: ''));
            }
          },
          home: Builder(builder: (_) => CustomExerciseScreen(exercise: edit ? mine : null, initialName: initial)), act: () async {
        for (final tap in taps) {
          await t.ensureVisible(tap.first);
          await t.pump(const Duration(milliseconds: 500));
          await t.tap(tap.first);
          await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }
      });
      if (inWorkout) await t.runAsync(WorkoutManager().discardWorkout);
    }

    final muscles = [
      find.text('Main muscle'), find.text('Quads'), find.text('Also trains'), find.text('Glutes'), find.text('Core'),
    ];
    testWidgets('own new ${b.name}', (t) => own(t, 'new', initial: ''));
    testWidgets('own full ${b.name}', (t) => own(t, 'full', size: const Size(390, 1100), taps: [...muscles, find.text('Done')]));
    testWidgets('own edit ${b.name}', (t) => own(t, 'edit', edit: true, size: const Size(390, 1160), taps: [find.text('Main muscle'), find.text('Glutes')]));
    testWidgets('own also ${b.name}', (t) => own(t, 'also', taps: muscles));
    testWidgets('own main ${b.name}', (t) => own(t, 'main', taps: [find.text('Main muscle')]));
    testWidgets('own deleted ${b.name}', (t) => own(t, 'deleted', initial: 'Squat',
        sql: "update exercises set is_deleted = 1 where name = 'Squat'", taps: [find.text('Create exercise')]));
    testWidgets('own type ${b.name}', (t) => own(t, 'type', edit: true, taps: [find.text('Main muscle'), find.text('Upper Chest'), find.text('Time'), find.text('Save changes')]));
    testWidgets('own workout ${b.name}', (t) => own(t, 'workout', edit: true, inWorkout: true));
    testWidgets('own small ${b.name}', (t) => own(t, 'small', edit: true, size: const Size(320, 568)));
    testWidgets('own smallalso ${b.name}', (t) => own(t, 'smallalso', size: const Size(320, 568), taps: muscles));
    testWidgets('own large ${b.name}', (t) => own(t, 'large', edit: true, textScale: 1.3));
  }

  // Routine, and the page to add exercises.
  for (final b in Brightness.values) {
    Future<void> routine(WidgetTester t, String name, {Widget? home, bool edit = false, String? type, List<Finder> taps = const [], Size size = const Size(390, 844), double textScale = 1, bool bar = false, String? sql}) async {
      if (bar) running();
      RoutineWithExercises? loaded;
      rootBundle.clear();
      await shot(t, 'routine-$name-${b.name}', brightness: b, size: size, textScale: textScale,
          prepare: (db) async {
            if (sql != null) await db.customStatement(sql);
            loaded = (await db.watchAllRoutinesWithExercises().first).firstWhere((r) => r.exercises.length > 3);
          },
          home: home ?? Builder(builder: (_) => CreateRoutineScreen(routine: edit ? loaded : null)), act: () async {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
        await t.pump();
        if (type != null) await t.enterText(find.byType(TextField).first, type);
        t.testTextInput.hide();
        await t.pump();
        for (final tap in taps) {
          await t.tap(tap.first);
          await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }
      });
      if (bar) await t.runAsync(WorkoutManager().discardWorkout);
    }

    final options = find.byIcon(Icons.more_horiz_rounded);
    const small = Size(320, 568);
    testWidgets('routine new ${b.name}', (t) => routine(t, 'new'));
    testWidgets('routine edit ${b.name}', (t) => routine(t, 'edit', edit: true));
    testWidgets('routine small ${b.name}', (t) => routine(t, 'small', edit: true, size: small));
    testWidgets('routine large ${b.name}', (t) => routine(t, 'large', edit: true, textScale: 1.3));
    testWidgets('routine order ${b.name}', (t) => routine(t, 'order', edit: true, taps: [options, find.text('Reorder exercises')]));
    testWidgets('routine leave ${b.name}', (t) => routine(t, 'leave', edit: true, type: 'Push day', taps: [find.byIcon(Icons.close_rounded)]));
    const add = AddExerciseScreen(pick: ExercisePick(PickFor.routine, taken: {'Bench Press'}));
    const replace = AddExerciseScreen(
      pick: ExercisePick(PickFor.routine, taken: {'Bench Press'}, replaces: (name: 'Bench Press', category: 'Chest')),
    );
    final plus = find.byIcon(Icons.add_rounded);
    testWidgets('routine add ${b.name}', (t) => routine(t, 'add', home: add));
    testWidgets('routine picked ${b.name}', (t) => routine(t, 'picked', home: add, taps: [plus.at(1), plus.at(2)]));
    testWidgets('routine search ${b.name}', (t) => routine(t, 'search', home: add, type: 'curl'));
    testWidgets('routine none ${b.name}', (t) => routine(t, 'none', home: add, type: 'Zercher Squat'));
    testWidgets('routine muscles ${b.name}', (t) => routine(t, 'muscles', home: add, taps: [find.text('All muscles')]));
    testWidgets('routine own ${b.name}', (t) => routine(t, 'own', home: add, taps: [options]));
    testWidgets('routine deleted ${b.name}', (t) => routine(t, 'deleted',
        home: const AddExerciseScreen(pick: ExercisePick(PickFor.exercises)),
        sql: "update exercises set is_deleted = 1 where name = 'Squat'",
        type: 'squat', taps: [find.text('Squat'), find.text('Add 1 exercise')]));
    testWidgets('routine bar ${b.name}', (t) => routine(t, 'bar', edit: true, bar: true));
    testWidgets('routine baradd ${b.name}', (t) => routine(t, 'baradd', home: add, bar: true, taps: [plus.at(1)]));
    testWidgets('routine filled ${b.name}', (t) async {
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => const CreateRoutineScreen()),
        GoRoute(path: '/add_exercise', builder: (_, state) => AddExerciseScreen(pick: state.extra as ExercisePick)),
      ]);
      await routine(t, 'filled', home: Router.withConfig(config: router), type: 'Push day',
          taps: [find.text('Add exercises'), plus.at(1), plus.at(2), find.text('Add 2 exercises')]);
      router.dispose();
    });
    testWidgets('routine replace ${b.name}', (t) => routine(t, 'replace', home: replace));
    testWidgets('routine smalladd ${b.name}', (t) => routine(t, 'smalladd', home: add, size: small, taps: [plus.at(1)]));
    testWidgets('routine largeadd ${b.name}', (t) => routine(t, 'largeadd', home: add, textScale: 1.3));
  }

  // History and one past workout.
  for (final b in Brightness.values) {
    Future<void> history(WidgetTester t, String name, {String? type, List<Finder> taps = const [], Size size = const Size(390, 844), double textScale = 1, String? sql, Widget home = const WorkoutHistoryScreen()}) =>
        shot(t, 'history-$name-${b.name}', brightness: b, home: home, size: size, textScale: textScale,
            prepare: (db) async => sql == null ? null : db.customStatement(sql), act: () async {
          if (type != null) await t.enterText(find.byType(TextField), type);
          await t.pump();
          for (final tap in taps) {
            await t.ensureVisible(tap.last);
            await t.tap(tap.last);
            await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
            await t.pump(const Duration(milliseconds: 500));
          }
        });
    final calendar = find.byIcon(Icons.calendar_today_outlined);
    testWidgets('history list ${b.name}', (t) => history(t, 'list'));
    testWidgets('history search ${b.name}', (t) => history(t, 'search', type: 'squat'));
    testWidgets('history none ${b.name}', (t) => history(t, 'none', type: 'zzz'));
    testWidgets('history calendar ${b.name}', (t) => history(t, 'calendar', taps: [calendar]));
    testWidgets('history new ${b.name}', (t) => history(t, 'new', sql: 'delete from workouts'));
    testWidgets('history small ${b.name}', (t) => history(t, 'small', size: const Size(320, 568)));
    testWidgets('history smallcalendar ${b.name}', (t) => history(t, 'smallcalendar', size: const Size(320, 568), taps: [calendar]));
    testWidgets('history large ${b.name}', (t) => history(t, 'large', textScale: 1.3));

    final id = Platform.environment['SHOT_WORKOUT'] ?? '';
    final page = WorkoutDetailScreen(workoutId: id);
    testWidgets('history past ${b.name}', (t) => history(t, 'past', home: page, size: const Size(390, 1276)));
    testWidgets('history edit ${b.name}', (t) => history(t, 'edit', home: page, size: const Size(390, 1276), taps: [find.text('Edit')]));
    testWidgets('history smalledit ${b.name}', (t) => history(t, 'smalledit', home: page, size: const Size(320, 900), taps: [find.text('Edit')]));
    testWidgets('history delete ${b.name}', (t) => history(t, 'delete', home: page, taps: [find.text('Delete workout')]));
  }

  testWidgets('routine sheet', (t) => shot(t, 'sheet-dark', act: () => t.tap(find.byIcon(Icons.more_horiz_rounded).first)));


  testWidgets('running', (t) => shot(t, 'running-dark', act: () async => running()));
  testWidgets('running light', (t) => shot(t, 'running-light', brightness: Brightness.light, act: () async => running()));
  testWidgets('discard', (t) => shot(t, 'discard-dark', act: () async {
        running();
        await t.pump();
        showDiscardWorkoutDialog(t.element(find.byType(MainScreen)));
      }));
  testWidgets('undo', (t) => shot(t, 'undo-dark', act: () async {
        await t.drag(find.text('Leg Day (PPL)'), const Offset(-380, 0));
      }));

  // Active workout.
  void training({bool timed = false, bool resting = false}) {
    final manager = WorkoutManager()..startWorkout();
    manager.setStartTime(DateTime.now().subtract(const Duration(minutes: 24, seconds: 18)));
    for (final (name, type) in [('Bench Press', null), ('Pull-Ups', 'Bodyweight'), ('Plank', null)]) {
      manager.addExercise(model.Exercise(
        id: name,
        name: name,
        category: 'Chest',
        lastLog: '',
        exerciseType: type,
        trackingType: name == 'Plank' ? 'Time Based' : null,
      ));
    }
    Map<String, dynamic> set(num weight, int reps, {bool done = false, bool typed = false}) =>
        {'weight': weight, 'reps': reps, 'isCompleted': done ? 1 : 0, if (!done && !typed) 'isPrefilled': 1};
    manager.addLogsForExercise('Bench Press', [
      set(200, 8, done: true),
      set(82.5, 8, typed: true),
      {...set(80, 8), 'isSkipped': 1},
      set(80, 8),
      set(80, 8),
    ]);
    manager.addLogsForExercise('Pull-Ups', [set(0, 9), set(0, 9)]);
    manager.addLogsForExercise('Plank', [
      {'weight': 0, 'reps': 0, 'time': 60, 'isCompleted': 1},
      {
        'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 60,
        if (timed) 'runningSinceMs': DateTime.now().millisecondsSinceEpoch - 42000,
      },
      {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'targetTime': 60},
    ]);
    if (resting) RestTimerNotifier().start();
  }

  for (final b in Brightness.values) {
    Future<void> active(WidgetTester t, String name, Future<void> Function() act, {Size? size, double textScale = 1}) =>
        shot(t, 'active-$name-${b.name}', brightness: b, home: const ActiveWorkoutScreen(), size: size ?? const Size(390, 844),
            textScale: textScale, act: () async {
          await act();
          await t.pump();
        }).whenComplete(RestTimerNotifier().cancel);
    Future<void> settle(WidgetTester t) async {
      await t.pump();
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 500));
    }

    Future<void> open(WidgetTester t, Finder f) async {
      training();
      await settle(t);
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await settle(t);
    }

    testWidgets('active empty ${b.name}', (t) => active(t, 'empty', () async {}));
    testWidgets('active list ${b.name}', (t) => active(t, 'list', () async => training()));
    testWidgets('active end ${b.name}', (t) => active(t, 'end', () async {
          training(timed: true);
          await settle(t);
          await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
        }));
    testWidgets('active rest ${b.name}', (t) => active(t, 'rest', () async => training(resting: true)));
    testWidgets('active order ${b.name}', (t) => active(t, 'order', () => open(t, find.text('Exercises'))));
    testWidgets('active options ${b.name}', (t) => active(t, 'options', () => open(t, find.byIcon(Icons.more_horiz_rounded).first)));
    testWidgets('active note ${b.name}', (t) => active(t, 'note', () => open(t, find.text('Add note').first)));
    testWidgets('active target ${b.name}', (t) => active(t, 'target', () => open(t, find.text('1:00').last)));
    testWidgets('active start ${b.name}', (t) => active(t, 'start', () => open(t, find.byIcon(Icons.edit_outlined))));
    testWidgets('active remove ${b.name}', (t) => active(t, 'remove', () => open(t, find.text('4').first)));
    testWidgets('active undo ${b.name}', (t) => active(t, 'undo', () async {
          await open(t, find.text('4').first);
          await t.tap(find.text('Remove'));
        }));
    testWidgets('active small ${b.name}', (t) => active(t, 'small', () async => training(resting: true), size: const Size(320, 568)));
    testWidgets('active large text ${b.name}', (t) => active(t, 'large', () async => training(resting: true), textScale: 1.3));

    // Save, new record, summary.
    testWidgets('finish save ${b.name}', (t) => shot(t, 'save-${b.name}', brightness: b, home: const SaveWorkoutScreen(),
        prepare: (_) async => training()));
    for (final sheet in ['Start', 'End', 'Duration']) {
      testWidgets('finish $sheet ${b.name}', (t) => shot(t, 'save-$sheet-${b.name}', brightness: b,
          home: const SaveWorkoutScreen(), prepare: (_) async => training(), act: () async => t.tap(find.text(sheet))));
    }
    testWidgets('finish record ${b.name}', (t) => active(t, 'record', () async {
          training();
          WorkoutManager().addLogsForExercise('Bench Press', [
            {'weight': 80, 'reps': 3, 'isCompleted': 1},
            {'weight': 90, 'reps': 6, 'isCompleted': 0, 'isPrefilled': 1},
            {'weight': 80, 'reps': 8, 'isCompleted': 0, 'isPrefilled': 1},
          ]);
          await settle(t);
          await t.tap(find.byIcon(Icons.check_rounded).at(1));
        }));

    Future<void> saved(AppDatabase db, Map<String, List<(double, int, int?)>> exercises) async {
      final now = DateTime.now();
      await db.insertWorkout(WorkoutsCompanion.insert(
        id: 'shot',
        startTime: now.subtract(const Duration(minutes: 24)),
        endTime: Value(now),
        bodyweightKg: const Value(78),
      ));
      final rows = await db.watchAllExercises().first;
      for (final MapEntry(key: name, value: sets) in exercises.entries) {
        for (final (i, (weight, reps, time)) in sets.indexed) {
          await db.insertExerciseLog(ExerciseLogsCompanion.insert(
            workoutId: 'shot',
            exerciseId: Value(rows.where((e) => e.name == name).firstOrNull?.id),
            exerciseName: name, setNumber: i + 1, weight: weight, reps: reps, time: Value(time),
          ));
        }
      }
    }

    const summary = WorkoutSummaryScreen(workoutId: 'shot');
    testWidgets('finish summary records ${b.name}', (t) => shot(t, 'summary-records-${b.name}', brightness: b, home: summary,
        size: const Size(390, 1180),
        prepare: (db) => saved(db, {
              'Bench Press': [(80, 8, null), (80, 7, null), (90, 6, null)],
              'Plank': [(0, 0, 65), (0, 0, 60)],
              'Single Arm Half Kneeling Cable Lateral Raise': [(10, 12, null)],
            })));
    testWidgets('finish summary plain ${b.name}', (t) => shot(t, 'summary-plain-${b.name}', brightness: b, home: summary,
        prepare: (db) => saved(db, {
              'Barbell Row': [(40, 30, null), (40, 30, null), (40, 29, null), (40, 10, null)],
              'Plank': [(0, 0, 40), (0, 0, 40)],
            })));
    testWidgets('finish summary first ${b.name}', (t) => shot(t, 'summary-first-${b.name}', brightness: b, home: summary,
        size: const Size(320, 568), textScale: 1.2,
        prepare: (db) async {
          await db.delete(db.exerciseLogs).go();
          await db.delete(db.workouts).go();
          await saved(db, {'Squat': [(40, 10, null), (40, 10, null), (40, 8, null)]});
        }));
  }
}
