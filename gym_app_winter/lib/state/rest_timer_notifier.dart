import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/main.dart';
import 'package:gym_app_winter/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RestTimerNotifier extends ChangeNotifier {
  static final RestTimerNotifier _instance = RestTimerNotifier._internal();
  factory RestTimerNotifier() => _instance;
  RestTimerNotifier._internal();

  static const int defaultSeconds = 90;
  static const _endAtPrefKey = 'restTimerEndAtMs';
  static const _totalPrefKey = 'restTimerTotalSeconds';

  int _totalTime = defaultSeconds;
  bool _isRunning = false;
  Timer? _timer;

  // The countdown is anchored to a wall-clock deadline rather than decremented
  // per tick, because iOS suspends Dart timers while the screen is off.
  DateTime? _endAt;
  int _lastNotifiedRemaining = -1;

  int get totalTime => _totalTime;
  int get remainingTime {
    if (!_isRunning || _endAt == null) return 0;
    final ms = _endAt!.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
  bool get isRunning => _isRunning;
  DateTime? get endAt => _isRunning ? _endAt : null;

  void start({int seconds = defaultSeconds}) {
    _totalTime = seconds;
    _setDeadline(DateTime.now().add(Duration(seconds: _totalTime)));
    _isRunning = true;
    _startTicking();
    notifyListeners();
  }

  /// Resumes a countdown that was running when the app was killed. The OS
  /// notification is already scheduled, so only the in-app state comes back.
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final endMs = prefs.getInt(_endAtPrefKey);
    if (endMs == null || _isRunning) return;
    final endAt = DateTime.fromMillisecondsSinceEpoch(endMs);
    if (!endAt.isAfter(DateTime.now())) {
      _clearPersisted();
      return;
    }
    _endAt = endAt;
    _totalTime = prefs.getInt(_totalPrefKey) ?? defaultSeconds;
    _isRunning = true;
    _startTicking();
    notifyListeners();
  }

  void _startTicking() {
    _timer?.cancel();
    _lastNotifiedRemaining = -1;
    // Sub-second polling so the display flips close to each second boundary
    // even after adjust() shifts the deadline off the tick phase.
    _timer = Timer.periodic(const Duration(milliseconds: 250), _tick);
  }

  void _tick(Timer timer) {
    final remaining = remainingTime;
    if (remaining <= 0) {
      _finish();
    } else if (remaining != _lastNotifiedRemaining) {
      _lastNotifiedRemaining = remaining;
      notifyListeners();
    }
  }

  void adjust(int seconds) {
    // Once a countdown has finished, adding time starts a fresh one rather
    // than being ignored, so the user doesn't have to close and reopen the
    // popup to rest again.
    if (!_isRunning) {
      if (seconds > 0) start(seconds: seconds);
      return;
    }
    final remaining = max(5, remainingTime + seconds);
    _setDeadline(DateTime.now().add(Duration(seconds: remaining)));
    notifyListeners();
  }

  void _setDeadline(DateTime endAt) {
    _endAt = endAt;
    _lastNotifiedRemaining = -1;
    NotificationService().scheduleRestComplete(endAt).catchError((e) {
      debugPrint('Scheduling rest notification failed: $e');
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.setInt(_endAtPrefKey, endAt.millisecondsSinceEpoch);
      prefs.setInt(_totalPrefKey, _totalTime);
    }).catchError((e) {
      debugPrint('Persisting rest timer failed: $e');
    });
  }

  void _clearPersisted() {
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove(_endAtPrefKey);
      prefs.remove(_totalPrefKey);
    }).catchError((e) {
      debugPrint('Clearing rest timer failed: $e');
    });
  }

  void _finish() async {
    // If the deadline passed while the app was suspended, the scheduled OS
    // notification has already alerted the user; firing haptics and a toast
    // on resume would just be stale noise.
    final overdue = _endAt != null &&
        DateTime.now().difference(_endAt!) > const Duration(seconds: 2);
    _isRunning = false;
    _endAt = null;
    _timer?.cancel();
    _clearPersisted();
    notifyListeners();
    if (overdue) return;

    // In the background on iOS the scheduled notification makes the sound;
    // replacing it here would silence it.
    final inBackground = defaultTargetPlatform == TargetPlatform.iOS &&
        (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) !=
            AppLifecycleState.resumed;
    if (!inBackground) {
      NotificationService().playRestComplete().catchError((e) {
        debugPrint('Rest complete sound failed: $e');
      });
    }

    // Double haptic feedback pattern
    HapticFeedback.vibrate();
    await Future.delayed(const Duration(milliseconds: 150));
    HapticFeedback.vibrate();

    // Show 1-second toast
    scaffoldMessengerKey.currentState?.clearSnackBars();
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(
          "Rest complete!",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF5048D4),
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: EdgeInsets.fromLTRB(48, 0, 48, 80),
        elevation: 6,
      ),
    );
  }

  void cancel() {
    _timer?.cancel();
    _totalTime = defaultSeconds;
    _endAt = null;
    _isRunning = false;
    _clearPersisted();
    NotificationService().cancelRestComplete().catchError((e) {
      debugPrint('Cancelling rest notification failed: $e');
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
