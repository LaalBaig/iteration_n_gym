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
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart' as model;
import 'package:gym_app_winter/navigation/popup_observer.dart';
import 'package:gym_app_winter/screens/active_workout_screen.dart';
import 'package:gym_app_winter/screens/main_screen.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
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

  testWidgets('routine sheet', (t) => shot(t, 'sheet-dark', act: () => t.tap(find.byIcon(Icons.more_horiz_rounded).first)));

  void running() {
    final manager = WorkoutManager()..startWorkout();
    manager.addExercise(model.Exercise(id: 'x', name: 'Bench Press', category: 'Chest', lastLog: ''));
    manager.addLogsForExercise('Bench Press', [
      for (var i = 0; i < 4; i++) {'weight': 60, 'reps': 8, 'isCompleted': i < 2 ? 1 : 0},
    ]);
    manager.minimize();
  }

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
  }
}
