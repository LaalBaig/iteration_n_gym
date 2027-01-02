import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';

/// The large field at the top of a page that gives something its name.
class AppNameField extends StatelessWidget {
  const AppNameField({
    super.key,
    required this.controller,
    required this.hint,
    this.focusNode,
    this.capitalization = TextCapitalization.sentences,
    this.maxLength,
    this.onChanged,
    this.onSheet = false,
  });

  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final TextCapitalization capitalization;
  final int? maxLength;
  final VoidCallback? onChanged;

  /// On a sheet: a lighter field, with a cross to empty it.
  final bool onSheet;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
      controller: controller,
      focusNode: focusNode,
      maxLength: maxLength,
      onChanged: (_) => onChanged?.call(),
      textCapitalization: capitalization,
      textInputAction: TextInputAction.done,
      cursorColor: p.purple,
      style: AppText.section.copyWith(color: p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppText.section.copyWith(color: p.secondary),
        counterText: '',
        filled: true,
        fillColor: onSheet ? p.raised : p.card,
        suffixIcon: onSheet && controller.text.isNotEmpty
            ? AppIconButton(
                icon: Icons.close_rounded,
                semanticLabel: 'Clear the name',
                color: p.secondary,
                onTap: () {
                  controller.clear();
                  onChanged?.call();
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.fieldRadius),
          borderSide: BorderSide.none,
        ),
      ),
    ));
  }
}
