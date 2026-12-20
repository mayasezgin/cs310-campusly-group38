import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// Student or club: two cards with an icon, the account type and what it
/// is for. The chosen one is green with a check.
///
/// The cards sit side by side, or one above the other when they would be
/// too narrow, such as with large text. With [onChanged] null they can't be
/// changed, for example while the account is being saved.
class AccountRoleSelector extends StatelessWidget {
  const AccountRoleSelector({
    super.key,
    required this.role,
    required this.onChanged,
  });

  final UserRole role;
  final ValueChanged<UserRole>? onChanged;

  @override
  Widget build(BuildContext context) {
    final options = [
      _RoleOption(
        role: UserRole.student,
        icon: Icons.school_outlined,
        label: 'Student',
        description: 'Share projects and join teams',
        selected: role == UserRole.student,
        onChanged: onChanged,
      ),
      _RoleOption(
        role: UserRole.club,
        icon: Icons.groups_outlined,
        label: 'Club',
        description: 'Publish events for your club',
        selected: role == UserRole.club,
        onChanged: onChanged,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final sideBySide = constraints.maxWidth / scale >= 320;
        if (!sideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              options[0],
              const SizedBox(height: AppSpacing.sm),
              options[1],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: options[0]),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: options[1]),
            ],
          ),
        );
      },
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.role,
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.onChanged,
  });

  final UserRole role;
  final IconData icon;
  final String label;
  final String description;
  final bool selected;
  final ValueChanged<UserRole>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onChanged != null;

    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Material(
          color: selected ? AppColors.dining : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            side: selected
                ? const BorderSide(
                    color: AppColors.primary,
                    width: AppBorders.focused,
                  )
                : AppBorders.hairline,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled && !selected ? () => onChanged!(role) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.control),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: AppColors.primary, size: AppIconSize.lg),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: textTheme.titleSmall?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            description,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: AppIconSize.md,
                      color: selected ? AppColors.primary : AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
