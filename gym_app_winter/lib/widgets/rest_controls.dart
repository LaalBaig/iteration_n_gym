import 'package:flutter/material.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// The round button next to a main button: starts a rest. While one runs it
/// shows the time left, and a tap opens the controls.
class RestButton extends StatelessWidget {
  const RestButton({super.key});

  void _open(BuildContext context) => showAppSheet<void>(
        context,
        title: 'Rest',
        children: (_) => const [_RestSheet()],
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: RestTimerNotifier(),
        builder: (context, _) {
          final rest = RestTimerNotifier();
          final p = context.palette;
          final left = formatClock(rest.remainingTime);
          return BouncingButton(
            onTap: rest.isRunning ? () => _open(context) : rest.start,
            semanticLabel: rest.isRunning ? 'Rest, $left left. Change or skip' : 'Start rest timer',
            child: Container(
              width: AppSize.mainButton,
              height: AppSize.mainButton,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: rest.isRunning ? p.heat[1] : p.raised, shape: BoxShape.circle),
              child: rest.isRunning
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        left,
                        style: AppText.link.copyWith(
                          fontWeight: FontWeight.w700,
                          color: p.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    )
                  : Icon(Icons.timer_outlined, size: 24, color: p.text),
            ),
          );
        },
      );
}

/// Closes by itself when the rest is over or skipped.
class _RestSheet extends StatefulWidget {
  const _RestSheet();

  @override
  State<_RestSheet> createState() => _RestSheetState();
}

class _RestSheetState extends State<_RestSheet> {
  @override
  void initState() {
    super.initState();
    RestTimerNotifier().addListener(_changed);
  }

  void _changed() {
    if (!mounted) return;
    if (RestTimerNotifier().isRunning) {
      setState(() {});
    } else {
      RestTimerNotifier().removeListener(_changed);
      // Something may lie on top of the sheet by now.
      if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    RestTimerNotifier().removeListener(_changed);
    super.dispose();
  }

  @override
  // Not const, so it is drawn again with every second.
  // ignore: prefer_const_constructors
  Widget build(BuildContext context) => RestPill();
}

/// The running rest: time left, 15 seconds less or more, and "Skip".
class RestPill extends StatelessWidget {
  const RestPill({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rest = RestTimerNotifier();
    Widget adjust(int seconds) => BouncingButton(
          onTap: () => rest.adjust(seconds),
          semanticLabel: '${seconds.abs()} seconds ${seconds < 0 ? 'less' : 'more'}',
          child: SizedBox(
            width: AppSize.touch,
            height: AppSize.touch,
            child: Center(
              child: Text(
                '${seconds < 0 ? '−' : '+'}${seconds.abs()}',
                style: AppText.link.copyWith(fontWeight: FontWeight.w700, color: p.text),
              ),
            ),
          ),
        );
    return Container(
      height: AppSize.mainButton,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(color: p.raised, shape: const StadiumBorder()),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (rest.remainingTime / rest.totalTime).clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: p.heat[1]),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: AppText.scaled(20), right: 6),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatClock(rest.remainingTime),
                          style: AppText.section.copyWith(
                            height: 24 / 20,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text('Rest', style: AppText.label.copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                adjust(-15),
                adjust(15),
                const SizedBox(width: 4),
                AppButton(label: 'Skip', semanticLabel: 'Skip rest', kind: AppButtonKind.main, onTap: rest.cancel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
