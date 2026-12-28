import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Shows the running workout outside the app: a Live Activity on iOS
/// (`ios/LiveWorkout`), a foreground service notification on Android
/// (`LiveWorkoutService.kt`). This class decides what they show and passes
/// their button presses to [WorkoutManager]; the native side only draws.
class LiveWorkout {
  static final LiveWorkout _instance = LiveWorkout._internal();
  factory LiveWorkout() => _instance;
  LiveWorkout._internal();

  @visibleForTesting
  static const channel = MethodChannel('gym_app_winter/live_workout');

  bool _attached = false;
  String? _sent;
  Timer? _debounce;

  /// Call once, after an interrupted workout was restored.
  Future<void> attach() async {
    if (_attached || kIsWeb) return;
    _attached = true;
    channel.setMethodCallHandler(_onCall);
    WorkoutManager().addListener(_schedulePush);
    RestTimerNotifier().addListener(_schedulePush);
    // Presses made while the app wasn't running (iOS).
    final waiting = await _invoke<List<dynamic>>('ready') ?? const [];
    for (final press in waiting) {
      _perform(press as Map);
    }
    await _push(force: true);
  }

  @visibleForTesting
  void detach() {
    _attached = false;
    _sent = null;
    _debounce?.cancel();
    channel.setMethodCallHandler(null);
    WorkoutManager().removeListener(_schedulePush);
    RestTimerNotifier().removeListener(_schedulePush);
  }

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method != 'action') throw MissingPluginException();
    _perform(call.arguments as Map);
    // Answer only when all is stored and shown: iOS may suspend the app again
    // right after, which would leave the usual debounce timers hanging.
    await Future.wait([WorkoutManager().flushDraft(), _push()]);
  }

  void _perform(Map press) {
    final action = WorkoutAction.values.asNameMap()[press['action']];
    if (action == null) return;
    WorkoutManager().perform(action, press['exercise'] as String, press['index'] as int);
  }

  /// Both notifiers also fire every second for the clocks. Those are drawn by
  /// the system, so [content] only differs when something really changed.
  void _schedulePush() {
    if (_debounce?.isActive ?? false) return;
    if (jsonEncode(content()) == _sent) return;
    _debounce = Timer(const Duration(milliseconds: 200), _push);
  }

  Future<void> _push({bool force = false}) async {
    _debounce?.cancel();
    final data = content();
    final json = jsonEncode(data);
    if (json == _sent && !force) return;
    _sent = json;
    await (data == null ? _invoke<void>('end') : _invoke<void>('update', data));
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } catch (e) {
      debugPrint('Live workout "$method" failed: $e');
      return null;
    }
  }

  /// What to show, or null without a workout.
  @visibleForTesting
  static Map<String, dynamic>? content() {
    final manager = WorkoutManager();
    if (!manager.isActive) return null;
    final step = manager.currentStep;
    final rest = RestTimerNotifier();
    final restEndMs = rest.remainingTime > 0 ? rest.endAt?.millisecondsSinceEpoch : null;
    final since = step?.set['runningSinceMs'] as int?;
    final target = (step?.set['targetTime'] as int?) ?? 0;
    return {
      'title': step?.exercise.name ??
          (manager.activeExercises.isEmpty ? 'Workout started' : 'All sets done'),
      'detail': step == null
          ? (manager.activeExercises.isEmpty ? 'Open the app to add an exercise' : 'Open the app to finish')
          : 'Set ${step.index + 1} of ${step.setCount} · ${_values(step)}',
      'progress': step == null ? '' : '${step.index + 1}/${step.setCount}',
      'exercise': step?.exercise.name ?? '',
      'index': step?.index ?? 0,
      'actions': [for (final a in step?.actions ?? const <WorkoutAction>[]) a.name],
      'workoutStartMs': manager.startTime!.millisecondsSinceEpoch,
      // A running set comes before the rest countdown.
      'timerStartMs': since ?? (restEndMs == null ? null : restEndMs - rest.totalTime * 1000),
      'timerEndMs': since == null ? restEndMs : (target > 0 ? since + target * 1000 : null),
      'timer': since != null ? 'set' : (restEndMs != null ? 'rest' : 'none'),
    };
  }

  static String _values(WorkoutStep step) {
    final weight = setWeight(step.set);
    final reps = (step.set['reps'] as int?) ?? 0;
    switch (step.variant) {
      case LogSetCardVariant.timed:
        final target = (step.set['targetTime'] as int?) ?? 0;
        if (target <= 0) return 'no target time';
        return '${target ~/ 60}:${(target % 60).toString().padLeft(2, '0')}';
      case LogSetCardVariant.bodyweight:
        return reps > 0 ? '$reps reps' : 'enter reps in the app';
      case LogSetCardVariant.weighted:
        if (weight > 0 && reps > 0) return '${formatWeight(weight)} kg × $reps';
        return 'enter weight and reps in the app';
    }
  }
}
