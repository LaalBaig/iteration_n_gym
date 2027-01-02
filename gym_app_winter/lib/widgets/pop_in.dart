import 'package:flutter/material.dart';

/// Lets [child] jump in once, for a reward. Still when the phone is set to
/// reduce motion.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  static const _length = Duration(milliseconds: 600);

  late final _controller = AnimationController(vsync: this, duration: widget.delay + _length);
  late final _jump = CurvedAnimation(
    parent: _controller,
    curve: Interval(widget.delay.inMilliseconds / _controller.duration!.inMilliseconds, 1),
  );
  static final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.3, end: 1.25).chain(CurveTween(curve: Curves.easeOut)), weight: 60),
    TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 40),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _jump.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _jump,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: (_jump.value / 0.6).clamp(0, 1),
          child: Transform.scale(scale: _scale.transform(_jump.value), child: child),
        ),
      );
}
