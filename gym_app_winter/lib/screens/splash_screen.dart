import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gym_app_winter/services/live_workout.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';

/// The app's icon while the app starts. On an iPhone it takes over from the
/// launch screen (ios/Runner/Base.lproj/LaunchScreen.storyboard), which shows
/// the same icon at the same place: change both together.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  bool _isStarted = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      // Already there on an iPhone.
      value: defaultTargetPlatform == TargetPlatform.iOS ? 1 : 0,
    );

    _scale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    // The launch screen stays until the icon can be drawn, or it would blink.
    WidgetsBinding.instance.deferFirstFrame();
  }

  String get _icon => Theme.of(context).brightness == Brightness.dark
      ? 'assets/icon/app_icon_nobg_white.png'
      : 'assets/icon/app_icon_nobg.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isStarted) return;
    _isStarted = true;
    precacheImage(AssetImage(_icon), context).whenComplete(() {
      WidgetsBinding.instance.allowFirstFrame();
      if (mounted) _run();
    });
  }

  Future<void> _run() async {
    await _controller.forward();
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    await _controller.animateBack(0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInBack);
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool('hasCompletedOnboarding') ?? false;
    // Bring back a workout (and rest countdown) left running when the app
    // was killed. Done here rather than in main() so the global minimized
    // bar doesn't appear over the splash animation.
    if (done) await _restoreInProgressSession();
    // After the restore, or a notification left by a killed app would end.
    LiveWorkout().attach();
    if (mounted) context.go(done ? '/' : '/onboarding');
  }

  Future<void> _restoreInProgressSession() async {
    try {
      await WorkoutManager().restoreDraft();
      await RestTimerNotifier().restore();
    } catch (e) {
      debugPrint('Restoring in-progress session failed: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.palette.page,
        // The middle of the whole screen, as on the launch screen.
        body: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Opacity(
              opacity: _opacity.value,
              child: Transform.scale(scale: _scale.value, child: child),
            ),
            child: Image.asset(_icon, width: 160, height: 160),
          ),
        ),
      );
}
