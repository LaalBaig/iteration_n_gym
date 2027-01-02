import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';

/// The fixed place for a page's main button, with the page fading out above.
/// Goes at the bottom of a `Stack`; [heightOf] is what it covers.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  static double heightOf(BuildContext context) =>
      12 + AppSize.mainButton + MediaQuery.viewPaddingOf(context).bottom.clamp(AppSize.margin, 34.0);

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BottomFade(),
          Container(
            height: heightOf(context),
            alignment: Alignment.topCenter,
            color: context.palette.page,
            padding: const EdgeInsets.fromLTRB(AppSize.margin, 12, AppSize.margin, 0),
            child: SizedBox(height: AppSize.mainButton, width: double.infinity, child: child),
          ),
        ],
      );
}

/// A page under a [BottomActionBar], or without one when [button] is null. While the user types the bar makes room.
class ActionPage extends StatelessWidget {
  const ActionPage({super.key, this.button, required this.children, this.onBack, this.closes = false, this.trailing, this.extraBottom = 0});

  final Widget? button;
  final List<Widget> children;
  final VoidCallback? onBack;

  /// Leaving throws something away: a cross labelled "Cancel", not "Back".
  final bool closes;

  /// At the right, in line with "Back".
  final Widget? trailing;

  /// More room under the page, for what floats above the bar.
  final double extraBottom;

  @override
  Widget build(BuildContext context) {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: context.palette.page,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onBack != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Row(
                    children: [
                      AppBackButton(onTap: onBack!, closes: closes),
                      const Spacer(),
                      if (trailing != null) Padding(padding: const EdgeInsets.only(right: 4), child: trailing),
                    ],
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          AppSize.margin,
                          0,
                          AppSize.margin,
                          typing ? AppSize.margin : BottomActionBar.heightOf(context) + 24 + extraBottom,
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                      ),
                    ),
                    if (!typing && button != null)
                      Positioned(left: 0, right: 0, bottom: 0, child: BottomActionBar(child: button!)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onTap, this.closes = false});

  final VoidCallback onTap;
  final bool closes;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: closes ? 'Cancel' : 'Back',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: AppSize.touch,
            child: Icon(closes ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded, size: closes ? 26 : 22),
          ),
        ),
      );
}
