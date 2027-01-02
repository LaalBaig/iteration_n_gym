import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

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
  });

  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final TextCapitalization capitalization;
  final int? maxLength;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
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
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.fieldRadius),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
