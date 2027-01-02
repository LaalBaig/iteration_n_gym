import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/screens/onboarding_screen.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  void reset() {
    Bodyweight.kg.value = null;
    DisplayName.value.value = null;
    WeeklyGoal.goals.value = const WeeklyGoals();
  }

  Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(reset);
    reset();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp.router(
      routerConfig: GoRouter(initialLocation: '/onboarding', routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: '/', builder: (_, _) => const Text('the app')),
      ]),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('name and body weight can be skipped; the goal is saved', (tester) async {
    await open(tester);
    expect(tester.testTextInput.isVisible, isTrue);
    await tap(tester, find.text('Skip'));
    expect(find.text('Your body weight'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
    await tap(tester, find.text('Skip'));
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Skip'), findsNothing);
    expect(find.textContaining('Reach 3 days'), findsOneWidget);
    await tap(tester, find.text('5'));
    expect(find.textContaining('Reach 5 days'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('hasCompletedOnboarding'), isNull);
    await tap(tester, find.text('Continue'));
    expect(prefs.getBool('hasCompletedOnboarding'), isTrue);
    expect(WeeklyGoal.goals.value.of(DateTime.now()), 5);
    expect(DisplayName.value.value, isNull);
    expect(Bodyweight.kg.value, isNull);
    expect(find.text('You’re all set'), findsOneWidget);
    expect(find.text('0 of 5 days'), findsOneWidget);
    await tap(tester, find.text('Start training'));
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('the keyboard leads on, a wrong weight stops, and back keeps what was typed', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'Sam Lee ');
    await tester.pump();
    expect(find.text('Skip'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.text('Your body weight'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.enterText(find.byType(TextField), '0');
    await tap(tester, find.text('Continue'));
    expect(find.text('Type a weight above 0.'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Clear the weight'));
    expect(find.text('Type a weight above 0.'), findsNothing);
    expect(find.text('Skip'), findsOneWidget);

    // The phone's own back goes one step back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Sam Lee '), findsOneWidget);
    await tap(tester, find.text('Continue'));
    await tap(tester, find.text('Continue')); // empty: none
    await tap(tester, find.text('Continue'));
    expect(DisplayName.value.value, 'Sam Lee');
    expect(find.text('You’re all set, Sam'), findsOneWidget);
  });

  testWidgets('the field stays in view on a small phone with the keyboard open', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    await open(tester, size: const Size(320, 568));
    for (final next in ['Skip', 'Skip']) {
      final field = tester.getRect(find.byType(TextField));
      expect(field.bottom, lessThanOrEqualTo(tester.getRect(find.text('Continue')).top));
      expect(field.top, greaterThanOrEqualTo(44));
      await tap(tester, find.text(next));
    }
    expect(tester.takeException(), isNull);
  });
}
