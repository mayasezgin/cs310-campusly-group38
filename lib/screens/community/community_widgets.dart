import 'package:flutter/material.dart';

import '../../theme/club_theme.dart';

/// Pushes [screen] with the Campusly palette, like the club screens.
Future<T?> pushCommunityScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(
      context,
    ).push<T>(MaterialPageRoute(builder: (_) => ClubTheme(child: screen)));

/// Splits comma-separated text into trimmed items, without empty items or
/// repeats (ignoring case). For example `"Flutter, UI ,flutter"` gives
/// `["Flutter", "UI"]`.
List<String> parseCommaList(String text) {
  final seen = <String>{};
  final items = <String>[];
  for (final part in text.split(',')) {
    final item = part.trim();
    if (item.isEmpty) continue;
    if (seen.add(item.toLowerCase())) items.add(item);
  }
  return items;
}

/// Validator for a comma-separated list field, such as tags or skills.
String? Function(String?) commaListValidator(
  String fieldName, {
  required int maxItems,
  required int maxLength,
  bool required = false,
}) => (value) {
  final items = parseCommaList(value ?? '');
  if (required && items.isEmpty) {
    return '$fieldName are required.';
  }
  if (items.length > maxItems) {
    return 'Add at most $maxItems ${fieldName.toLowerCase()}.';
  }
  for (final item in items) {
    if (item.length > maxLength) {
      return '"$item" is too long (at most $maxLength characters).';
    }
  }
  return null;
};

/// Validator for an optional web link.
String? Function(String?) optionalLinkValidator({required int maxLength}) =>
    (value) {
      final link = value?.trim() ?? '';
      if (link.isEmpty) return null;
      if (!link.startsWith('http://') && !link.startsWith('https://')) {
        return 'Links must start with http:// or https://';
      }
      if (link.length > maxLength) {
        return 'Link must be at most $maxLength characters.';
      }
      if (Uri.tryParse(link)?.host.isEmpty ?? true) {
        return 'Enter a valid link.';
      }
      return null;
    };

/// Asks before a destructive action. Completes with true when confirmed.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Shows [message] in a SnackBar, replacing the current one.
void showCommunitySnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
