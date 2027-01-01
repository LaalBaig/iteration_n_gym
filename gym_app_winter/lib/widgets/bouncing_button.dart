import 'package:flutter/material.dart';

/// Press feedback for everything tappable: shrinks and dims while held.
/// Without [onTap] it is disabled and stays dimmed.
class BouncingButton extends StatefulWidget {
  const BouncingButton({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleFactor = 0.96,
    this.opacityFactor = 0.8,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleFactor;
  final double opacityFactor;

  /// Spoken in place of the texts inside [child].
  final String? semanticLabel;

  @override
  State<BouncingButton> createState() => _BouncingButtonState();
}

class _BouncingButtonState extends State<BouncingButton> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
  late final _press = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

  @override
  void dispose() {
    _press.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTapDown: enabled ? (_) => _controller.forward() : null,
        onTapUp: enabled ? (_) => _controller.reverse() : null,
        onTapCancel: enabled ? _controller.reverse : null,
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _press,
          child: widget.child,
          builder: (context, child) => Transform.scale(
            scale: 1 + (widget.scaleFactor - 1) * _press.value,
            child: Opacity(
              opacity: enabled ? 1 + (widget.opacityFactor - 1) * _press.value : 0.4,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
