import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/workout_tab.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/home_start_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  // See workout_detail_screen_test.dart for why DB work runs under runAsync.
  Future<void> seed({required bool withData}) async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
    DatabaseService().db = db;
    if (!withData) return;
    final now = DateTime.now();
    await db.addExercise(ExercisesCompanion.insert(id: 'bench', name: 'Bench Press', category: 'Chest', lastLog: ''));
    // Today, plus a week ago (not this week).
    for (final (id, at) in [('w1', now), ('w2', now.subtract(const Duration(days: 7)))]) {
      await db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: at, endTime: Value(at.add(const Duration(hours: 1)))));
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: id, exerciseId: const Value('bench'), exerciseName: 'Bench Press', setNumber: 1, weight: 100, reps: 5,
      ));
    }
    await db.insertRoutine('Upper A', [
      {'name': 'Bench Press', 'category': 'Chest'},
    ]);
  }

  Future<void> pumpHome(WidgetTester tester, {ThemeData? theme, bool withData = true, double textScale = 1}) async {
    // iPhone SE, with ResponsiveHelper scaled as the app's init() would.
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    ResponsiveHelper.screenWidth = 320;
    ResponsiveHelper.screenHeight = 568;
    addTearDown(() {
      tester.view.reset();
      ResponsiveHelper.screenWidth = 390;
      ResponsiveHelper.screenHeight = 844;
    });
    await tester.runAsync(() => seed(withData: withData));
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: WorkoutsTab()),
      ));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  for (final (dark, textScale) in [(false, 1.0), (true, 1.0), (false, 1.3)]) {
    testWidgets('week bar, start button and routines fit (${dark ? 'dark' : 'light'}, text ×$textScale)', (tester) async {
      await pumpHome(tester, theme: dark ? ThemeData.dark() : ThemeData.light(), textScale: textScale);
      expect(tester.takeException(), isNull);
      expect(find.byType(HomeStartPanel), findsOneWidget);
      expect(find.text('Workout'), findsOneWidget);
      expect(find.text('1 day trained'), findsOneWidget); // last week's workout doesn't count
      expect(find.text('Start workout'), findsOneWidget);
      expect(find.textContaining('wk'), findsNothing); // no streak any more
      if (textScale == 1) {
        // The first routine is visible without scrolling, even on an SE. The
        // real app adds ~20 px of status bar on top, and the floating nav bar
        // covers ~96 px at the bottom.
        final routine = tester.getRect(find.text('Upper A'));
        expect(routine.bottom + 20, lessThan(568 - 96), reason: 'My Routines hidden behind the nav bar');
      } else {
        await tester.scrollUntilVisible(find.text('Upper A'), 200);
      }
      for (final label in ['Create', 'Explore']) {
        expect(find.text(label), findsOneWidget);
        if (textScale == 1) expect(tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines, isFalse, reason: label);
      }
      await teardown(tester);
    });
  }

  testWidgets('a new user sees an empty week and a centred empty routines state', (tester) async {
    await pumpHome(tester, withData: false);
    expect(tester.takeException(), isNull);
    expect(find.text('0 days trained'), findsOneWidget);
    // Centred between the Create/Explore row and the top of the nav bar
    // (72 + 16 + 8 px from the bottom with no safe-area inset).
    final buttons = tester.getRect(find.text('Explore'));
    final empty = tester.getRect(find.text('No routines yet. Create one above!'));
    final navTop = 568.0 - 96;
    expect(empty.center.dy, closeTo((buttons.bottom + navTop) / 2, 16));
    await teardown(tester);
  });
}
