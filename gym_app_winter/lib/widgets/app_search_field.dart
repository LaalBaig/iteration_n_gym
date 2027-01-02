import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';

/// "Search" on the page, with a cross to clear it. [semanticLabel] says what
/// it searches.
class AppSearchField extends StatelessWidget {
  const AppSearchField({super.key, required this.controller, required this.onChanged, required this.semanticLabel, this.onSheet = false});

  final TextEditingController controller;
  final VoidCallback onChanged;
  final String semanticLabel;

  /// Lighter, to be seen on a sheet.
  final bool onSheet;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.text);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        cursorColor: p.purple,
        style: style,
        decoration: InputDecoration(
          hint: Semantics(
            label: semanticLabel,
            excludeSemantics: true,
            child: Text('Search', style: style.copyWith(color: p.secondary)),
          ),
          filled: true,
          fillColor: onSheet ? p.raised : p.card,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSize.fieldRadius),
            borderSide: BorderSide.none,
          ),
          prefixIcon: Icon(Icons.search_rounded, size: 22, color: p.secondary),
          prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: AppSize.touch),
          suffixIcon: controller.text.isEmpty
              ? null
              : AppIconButton(
                  icon: Icons.close_rounded,
                  semanticLabel: 'Clear search',
                  color: p.secondary,
                  onTap: () {
                    controller.clear();
                    onChanged();
                  },
                ),
          suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: AppSize.touch),
        ),
      ),
    );
  }
}
