import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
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

/// Small rounded label, for tags, skills and statuses.
class CommunityChip extends StatelessWidget {
  const CommunityChip({
    super.key,
    required this.label,
    this.background = ClubPalette.mint,
    this.foreground = ClubPalette.primary,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of [CommunityChip]s that wraps onto new lines.
class CommunityChipWrap extends StatelessWidget {
  const CommunityChipWrap({super.key, required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [for (final label in labels) CommunityChip(label: label)],
    );
  }
}

/// Status colors for collaborations and requests.
abstract final class CommunityStatusColors {
  static const pending = (
    background: Color(0xFFFBEFC7),
    foreground: Color(0xFF8A6512),
  );
  static const accepted = (
    background: ClubPalette.mint,
    foreground: Color(0xFF255B43),
  );
  static const declined = (
    background: Color(0xFFFCE4D4),
    foreground: Color(0xFFA84C24),
  );
  static const closed = (
    background: ClubPalette.line,
    foreground: ClubPalette.muted,
  );
}

/// Centered message for an empty list, with an optional button.
class CommunityEmptyState extends StatelessWidget {
  const CommunityEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: ClubPalette.muted),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: ClubPalette.muted),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}
