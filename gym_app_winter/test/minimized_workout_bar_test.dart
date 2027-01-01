import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/navigation/popup_observer.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';

void main() {
  testWidgets('the workout bar never covers an open sheet', (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [PopupObserver()],
      // As in main.dart: the bar is above every page and sheet.
      builder: (context, child) => Stack(
        children: [child!, const Align(alignment: Alignment.bottomCenter, child: MinimizedWorkoutBar())],
      ),
      home: const Scaffold(),
    ));
    WorkoutManager()
      ..startWorkout()
      ..minimize();
    await tester.pump();
    expect(find.text('No exercises yet'), findsOneWidget);

    final answer = showDiscardWorkoutDialog(tester.element(find.byType(Scaffold)));
    await tester.pumpAndSettle();
    expect(find.text('No exercises yet'), findsNothing);
    await tester.tap(find.text('Discard workout'));
    await tester.pumpAndSettle();
    expect(await answer, isTrue);
    expect(find.text('No exercises yet'), findsOneWidget);

    await tester.runAsync(() => WorkoutManager().discardWorkout());
    await tester.pumpWidget(const SizedBox());
  });
}
