import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final timer = RestTimerNotifier();

  tearDown(timer.cancel);

  test('start runs a 90s countdown from the wall clock', () {
    timer.start();
    expect(timer.isRunning, isTrue);
    expect(timer.totalTime, 90);
    expect(timer.remainingTime, 90);
  });

  test('adjust shifts the deadline and never drops below 5s', () {
    timer.start();
    timer.adjust(15);
    expect(timer.remainingTime, 105);
    timer.adjust(-500);
    expect(timer.remainingTime, 5);
  });

  test('subtracting is ignored when the timer is not running', () {
    timer.adjust(-15);
    expect(timer.isRunning, isFalse);
    expect(timer.remainingTime, 0);
  });

  test('adding time after the timer stopped starts a fresh countdown', () {
    timer.adjust(15);
    expect(timer.isRunning, isTrue);
    expect(timer.totalTime, 15);
    expect(timer.remainingTime, 15);
  });

  test('cancel stops the countdown', () {
    timer.start();
    timer.cancel();
    expect(timer.isRunning, isFalse);
    expect(timer.remainingTime, 0);
  });
}
