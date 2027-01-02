import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

/// A list whose order is changed by its handles, for in a sheet. As high as
/// its rows; inside a `Flexible` it scrolls when there are too many.
class AppReorderList extends StatelessWidget {
  const AppReorderList({
    super.key,
    required this.itemCount,
    required this.keyOf,
    required this.nameOf,
    required this.onReorder,
    required this.itemBuilder,
  });

  final int itemCount;
  final Object Function(int index) keyOf;

  /// Spoken with the handle: "Move Bench Press".
  final String Function(int index) nameOf;

  /// The new index is the one after the row was taken out.
  final void Function(int oldIndex, int newIndex) onReorder;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ReorderableListView.builder(
      shrinkWrap: true,
      buildDefaultDragHandles: false,
      itemCount: itemCount,
      onReorderStart: (_) => HapticFeedback.selectionClick(),
      onReorderItem: onReorder,
      proxyDecorator: (child, _, _) => Material(
        color: p.raised,
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
        child: child,
      ),
      itemBuilder: (context, index) => DecoratedBox(
        key: ValueKey(keyOf(index)),
        decoration: BoxDecoration(
          border: index > 0 ? Border(top: BorderSide(color: p.raised)) : null,
        ),
        child: Row(
          children: [
            Expanded(child: itemBuilder(context, index)),
            ReorderableDragStartListener(
              index: index,
              child: Semantics(
                label: 'Move ${nameOf(index)}',
                child: SizedBox(
                  width: AppSize.touch,
                  height: 52,
                  child: Icon(Icons.drag_handle_rounded, size: 24, color: p.secondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
