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
import 'package:gym_app_winter/screens/main_screen.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_theme.dart';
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
    Future<void> Function()? act,
  }) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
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
            builder: (context, child) => Stack(
              children: [child!, const Align(alignment: Alignment.bottomCenter, child: MinimizedWorkoutBar())],
            ),
            home: const MainScreen(),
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
}
