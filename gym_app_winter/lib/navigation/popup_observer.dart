import 'package:flutter/material.dart';

/// Knows whether a sheet, dialog or menu is open. The bar of a running workout
/// is drawn above the navigator, so it must hide or it covers their buttons.
class PopupObserver extends NavigatorObserver {
  static final ValueNotifier<bool> isOpen = ValueNotifier<bool>(false);

  final _open = <Route<dynamic>>{};

  void _update(void Function() change) {
    change();
    isOpen.value = _open.isNotEmpty;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) _update(() => _open.add(route));
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(() => _open.remove(route));

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(() => _open.remove(route));
}
