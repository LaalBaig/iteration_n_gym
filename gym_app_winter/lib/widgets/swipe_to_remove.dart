import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// A row that slides left to show "Remove". Only a tap there removes it, so a
/// careless swipe does nothing.
class SwipeToRemove extends StatefulWidget {
  const SwipeToRemove({
    super.key,
    required this.child,
    required this.isOpen,
    required this.onOpenChanged,
    required this.onRemove,
    required this.semanticLabel,
    this.enabled = true,
  });

  final Widget child;
  final bool isOpen;
  final ValueChanged<bool> onOpenChanged;
  final VoidCallback onRemove;
  final String semanticLabel;
  final bool enabled;

  @override
  State<SwipeToRemove> createState() => _SwipeToRemoveState();
}

class _SwipeToRemoveState extends State<SwipeToRemove> with SingleTickerProviderStateMixin {
  static const _width = 96.0;

  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: widget.isOpen ? 1 : 0,
  );

  @override
  void didUpdateWidget(SwipeToRemove oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOpen != widget.isOpen) _settle(widget.isOpen);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _settle(bool open) => _slide.animateTo(open ? 1 : 0, curve: Curves.easeOut);

  void _onDragEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final open = speed.abs() > 300 ? speed < 0 : _slide.value > 0.5;
    _settle(open);
    if (open != widget.isOpen) widget.onOpenChanged(open);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onHorizontalDragUpdate: widget.enabled ? (d) => _slide.value -= d.primaryDelta! / _width : null,
      onHorizontalDragEnd: widget.enabled ? _onDragEnd : null,
      child: AnimatedBuilder(
        animation: _slide,
        child: widget.child,
        builder: (context, child) => Stack(
          alignment: Alignment.centerRight,
          children: [
            if (_slide.value > 0)
              Padding(
                padding: const EdgeInsets.only(right: AppSize.margin),
                child: SizedBox(
                  width: _width - 8,
                  child: BouncingButton(
                    onTap: widget.onRemove,
                    semanticLabel: widget.semanticLabel,
                    child: Container(
                      height: AppSize.touch,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(color: p.red, shape: const StadiumBorder()),
                      child: Text('Remove', style: AppText.link.copyWith(fontWeight: FontWeight.w700, color: p.card)),
                    ),
                  ),
                ),
              ),
            Transform.translate(offset: Offset(-_slide.value * _width, 0), child: child),
          ],
        ),
      ),
    );
  }
}
