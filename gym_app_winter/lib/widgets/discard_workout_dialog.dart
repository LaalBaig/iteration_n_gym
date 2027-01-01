import 'package:flutter/material.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';

/// Asks before a workout is thrown away. Returns `true` only if confirmed.
Future<bool?> showDiscardWorkoutDialog(BuildContext context) => showAppSheet<bool>(
      context,
      title: 'Discard this workout?',
      text: 'The sets you logged in this workout will not be saved.',
      children: (sheetContext) => [
        AppButton(
          label: 'Discard workout',
          danger: true,
          expand: true,
          height: 52,
          onTap: () => Navigator.pop(sheetContext, true),
        ),
        AppButton(
          label: 'Keep training',
          kind: AppButtonKind.main,
          expand: true,
          height: 52,
          onTap: () => Navigator.pop(sheetContext, false),
        ),
      ],
    );
