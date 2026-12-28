import 'package:flutter/services.dart';

/// Weights are kg with up to two decimals (22.5, 1.25). In a set map
/// `weight` may be an int or a double: read it with [setWeight], never with
/// `as int`.
double setWeight(Map<String, dynamic> set) => (set['weight'] as num?)?.toDouble() ?? 0;

/// "60", "22.5", "1.25".
String formatWeight(num weight) {
  final text = weight.toStringAsFixed(2);
  return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
}

/// Reads what [weightInputFormatter] lets through; 0 when there is no number.
/// Accepts a comma, which many phone keyboards show instead of a point.
double parseWeight(String text) {
  final normal = text.trim().replaceAll(',', '.');
  // "22." while the user is still typing.
  return double.tryParse(normal.endsWith('.') ? '${normal}0' : normal) ?? 0;
}

final _weightPattern = RegExp(r'^\d*([.,]\d{0,2})?$');

final weightInputFormatter = TextInputFormatter.withFunction(
  (oldValue, newValue) => _weightPattern.hasMatch(newValue.text) ? newValue : oldValue,
);
