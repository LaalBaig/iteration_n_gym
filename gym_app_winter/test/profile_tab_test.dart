import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/app_info.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/profile_tab.dart';
import 'package:gym_app_winter/state/appearance.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {int workouts = 0, Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues(prefs);
      final saved = await SharedPreferences.getInstance();
      Bodyweight.loadFrom(saved);
      DisplayName.loadFrom(saved);
      WeeklyGoal.loadFrom(saved);
      Appearance.loadFrom(saved);
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      DatabaseService().db = db;
      for (var i = 0; i < workouts; i++) {
        // The first is now, the others long ago.
        final start = i == 0 ? DateTime.now() : DateTime(2025, 5, i);
        await db.insertWorkout(WorkoutsCompanion.insert(id: '$i', startTime: start));
        for (var n = 1; n <= 2; n++) {
          await db.insertExerciseLog(ExerciseLogsCompanion.insert(
            workoutId: '$i', exerciseName: 'Squat', setNumber: n, weight: 60, reps: 5,
          ));
        }
      }
    });
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: ProfileTab())),
      GoRoute(path: '/export_history', builder: (_, _) => const Scaffold(body: Text('export page'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
    Bodyweight.kg.value = null;
    DisplayName.value.value = null;
    WeeklyGoal.goals.value = const WeeklyGoals();
    Appearance.mode.value = ThemeMode.system;
  }

  test('the version on the page is the version of the app', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('\nversion: $appVersion+'));
  });

  test('goals survive a restart, and unreadable ones are left out', () async {
    SharedPreferences.setMockInitialValues({});
    await WeeklyGoal.set(5, DateTime(2026, 10, 28)); // a Wednesday, before the clocks... and after them
    await WeeklyGoal.set(2, DateTime(2026, 11, 4));
    WeeklyGoal.goals.value = const WeeklyGoals();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(WeeklyGoal.prefsKey), '{"2026-10-26":5,"2026-11-02":2}');
    WeeklyGoal.loadFrom(prefs);
    expect([for (final d in [25, 26]) WeeklyGoal.goals.value.of(DateTime(2026, 10, d))], [3, 5]);
    expect(WeeklyGoal.goals.value.of(DateTime(2027)), 2);
    await prefs.setString(WeeklyGoal.prefsKey, 'x');
    WeeklyGoal.loadFrom(prefs);
    expect(WeeklyGoal.goals.value.of(DateTime(2027)), 3);
  });

  testWidgets('new user: what can be filled in, and nothing to export or clear', (tester) async {
    await open(tester);
    expect(find.text('Add your name'), findsOneWidget);
    expect(find.text('Your totals show here after your first workout'), findsOneWidget);
    expect(find.text('Export workout history'), findsNothing);
    expect(find.text('Clear all history'), findsNothing);
    expect(find.text('Privacy policy'), privacyPolicyUrl.isEmpty ? findsNothing : findsOneWidget);

    await tap(tester, find.text('Add your name'));
    await tester.enterText(find.byType(TextField), ' Sam ');
    await tap(tester, find.text('Save'));
    expect(DisplayName.value.value, 'Sam');
    expect(find.text('S'), findsOneWidget);
    // And it can be empty again.
    await tap(tester, find.text('Sam'));
    await tap(tester, find.bySemanticsLabel('Clear the name'));
    await tap(tester, find.text('Save'));
    expect(find.text('Add your name'), findsOneWidget);
    await close(tester);
  });

  testWidgets('weekly goal', (tester) async {
    await open(tester, workouts: 1);
    await tap(tester, find.text('Weekly goal'));
    expect(find.text('This week: 1 of 3 days'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('1 day a week'));
    expect(find.text('This week: 1 day, goal reached'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('4 days a week'));
    await tap(tester, find.text('Save'));
    expect(find.text('4 days'), findsOneWidget);
    expect(WeeklyGoal.goals.value.of(DateTime.now().subtract(const Duration(days: 7))), 3);
    await close(tester);
  });

  testWidgets('body weight: steps, a wrong value, and none', (tester) async {
    await open(tester, prefs: {Bodyweight.prefsKey: 78.0});
    await tap(tester, find.text('Body weight'));
    await tap(tester, find.bySemanticsLabel('Half a kilogram more'));
    await tap(tester, find.text('Save'));
    expect(find.text('78.5 kg'), findsOneWidget);

    await tap(tester, find.text('Body weight'));
    await tester.enterText(find.byType(TextField), '0');
    await tap(tester, find.text('Save'));
    expect(find.text('Type a weight above 0.'), findsOneWidget);
    expect(Bodyweight.kg.value, 78.5);
    await tap(tester, find.text('Remove body weight'));
    expect(Bodyweight.kg.value, isNull);
    await close(tester);
  });

  testWidgets('body weight: deleting all digits keeps the keyboard open', (tester) async {
    await open(tester, prefs: {Bodyweight.prefsKey: 78.0});
    await tap(tester, find.text('Body weight'));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    bool focused() => tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;
    expect(focused(), isTrue);

    // The steps and "kg" go away with the last digit and come back with the next.
    tester.testTextInput.enterText('');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Half a kilogram more'), findsNothing);
    expect(focused(), isTrue);
    tester.testTextInput.enterText('8');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Half a kilogram more'), findsOneWidget);
    expect(focused(), isTrue);
    await close(tester);
  });

  testWidgets('appearance can go back to the phone\'s own', (tester) async {
    await open(tester, prefs: {Appearance.prefsKey: true});
    expect(Appearance.mode.value, ThemeMode.dark);
    await tap(tester, find.text('Auto'));
    expect(Appearance.mode.value, ThemeMode.system);
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
    expect(prefs.containsKey(Appearance.prefsKey), isFalse);
    await tap(tester, find.text('Light'));
    expect(prefs.getBool(Appearance.prefsKey), isFalse);
    await close(tester);
  });

  testWidgets('clear: says what is lost, offers the export, and only then deletes', (tester) async {
    await open(tester, workouts: 3);
    expect(find.text('Training since May 2025'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    await tap(tester, find.text('Clear all history'));
    expect(find.textContaining('This deletes 3 workouts and 6 sets'), findsOneWidget);
    await tap(tester, find.text('Keep my history'));
    await tap(tester, find.text('Clear all history'));
    await tap(tester, find.text('Export first'));
    expect(find.text('export page'), findsOneWidget);
    expect((await tester.runAsync(() => db.select(db.workouts).get())), hasLength(3));
    tester.element(find.text('export page')).pop();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Clear all history'));
    await tap(tester, find.text('Delete 3 workouts'));
    expect(find.text('All history cleared'), findsOneWidget);
    expect(find.text('Clear all history'), findsNothing);
    expect((await tester.runAsync(() => db.select(db.workouts).get())), isEmpty);
    await close(tester);
  });

  testWidgets('the credit that the licence asks for', (tester) async {
    await open(tester);
    await tap(tester, find.text('Credits and licences'));
    expect(find.text('Body picture by Ryan Graves, CC BY 4.0, modified.'), findsOneWidget);
    expect(find.text('Original picture'), findsOneWidget);
    expect(find.text('Licence CC BY 4.0'), findsOneWidget);
    await tap(tester, find.text('Software licences'));
    expect(find.text('Fitness Tracker'), findsWidgets);
    await close(tester);
  });
}
