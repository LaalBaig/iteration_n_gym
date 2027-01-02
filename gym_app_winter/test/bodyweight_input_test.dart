import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/onboarding_screen.dart';
import 'package:gym_app_winter/screens/profile_tab.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  // See workout_detail_screen_test.dart for why DB work runs under runAsync.
  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    Bodyweight.kg.value = null;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await tester.runAsync(() async {
      db = AppDatabase.forTesting(
        DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
      );
      DatabaseService().db = db;
      await tester.pumpWidget(MaterialApp(home: screen));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump(const Duration(seconds: 1));
  }

  /// Types one key at a time, as a phone does: the formatter sees each step.
  Future<void> type(WidgetTester tester, String text) async {
    for (var i = 1; i <= text.length; i++) {
      final field = find.byType(TextField).hitTestable();
      final now = tester.widget<TextField>(field).controller!.text;
      await tester.enterText(field, now + text[i - 1]);
    }
  }

  Future<void> tapAndSave(WidgetTester tester, String label) async {
    await tester.runAsync(() async {
      await tester.tap(find.text(label));
      await Future.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
    Bodyweight.kg.value = null;
  }

  for (final typed in ['78,5', '78.5']) {
    testWidgets('Onboarding saves $typed', (tester) async {
      await pumpScreen(tester, const OnboardingScreen());
      await type(tester, 'Sam');
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await type(tester, typed);
      expect(find.text(typed), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tapAndSave(tester, 'Continue'); // the weekly goal
      expect(Bodyweight.kg.value, 78.5);
      await teardown(tester);
    });

    testWidgets('Profile saves $typed', (tester) async {
      await pumpScreen(tester, const Scaffold(body: ProfileTab()));
      await tester.tap(find.text('Body weight'));
      await tester.pumpAndSettle();
      await type(tester, typed);
      expect(find.text(typed), findsOneWidget);
      await tapAndSave(tester, 'Save');
      await tester.pumpAndSettle();
      expect(Bodyweight.kg.value, 78.5);
      expect(find.text('78.5 kg'), findsOneWidget);
      await teardown(tester);
    });
  }
}
