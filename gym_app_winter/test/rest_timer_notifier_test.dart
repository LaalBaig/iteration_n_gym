import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final timer = RestTimerNotifier();

  setUp(() => SharedPreferences.setMockInitialValues({}));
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

  test('restore resumes a countdown persisted before the app was killed',
      () async {
    final endAt = DateTime.now().add(const Duration(seconds: 42));
    SharedPreferences.setMockInitialValues({
      'restTimerEndAtMs': endAt.millisecondsSinceEpoch,
      'restTimerTotalSeconds': 90,
    });
    await timer.restore();
    expect(timer.isRunning, isTrue);
    expect(timer.totalTime, 90);
    expect(timer.remainingTime, inInclusiveRange(41, 42));
  });

  test('restore ignores a countdown that already expired', () async {
    SharedPreferences.setMockInitialValues({
      'restTimerEndAtMs':
          DateTime.now().subtract(const Duration(seconds: 5)).millisecondsSinceEpoch,
    });
    await timer.restore();
    expect(timer.isRunning, isFalse);
  });
}
