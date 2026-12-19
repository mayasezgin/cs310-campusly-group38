import 'package:flutter/material.dart';

import '../models/collaboration.dart';
import '../models/showcase.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import 'campusly_network_image.dart';

/// Skills or tags as small mint chips that wrap onto new lines.
///
/// With [maxShown], the rest are counted in a "+2" chip, for compact cards.
class SkillChips extends StatelessWidget {
  const SkillChips({super.key, required this.labels, this.maxShown});

  final List<String> labels;
  final int? maxShown;

  @override
  Widget build(BuildContext context) {
    final max = maxShown;
    final shown = max == null || labels.length <= max
        ? labels
        : labels.take(max).toList();
    final hidden = labels.length - shown.length;

    return Wrap(
      spacing: AppSpacing.xs + 2,
      runSpacing: AppSpacing.xs + 2,
      children: [
        for (final label in shown) _Chip(label: label),
        if (hidden > 0)
          Semantics(
            label: '$hidden more',
            excludeSemantics: true,
            child: _Chip(label: '+$hidden'),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.diningTone.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 3,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.diningTone.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A collaboration's availability as a small colored label: "2 spots
/// left" (or "Open" when [showSpots] is off), "Team full" or "Closed".
class CollaborationStatusPill extends StatelessWidget {
  const CollaborationStatusPill({
    super.key,
    required this.collaboration,
    this.showSpots = true,
  });

  final Collaboration collaboration;

  /// Whether an open collaboration shows how many spots are left. Turn it
  /// off where the numbers are shown next to the label.
  final bool showSpots;

  /// "1 spot" or "3 spots".
  static String spots(int count) => '$count ${count == 1 ? 'spot' : 'spots'}';

  @override
  Widget build(BuildContext context) {
    final (label, icon, background, foreground) = !collaboration.isOpen
        ? ('Closed', Icons.lock_outline, AppColors.background, AppColors.muted)
        : collaboration.isFull
        ? (
            'Team full',
            Icons.group_off_outlined,
            AppColors.noticesTone.background,
            AppColors.noticesTone.foreground,
          )
        : (
            showSpots ? '${spots(collaboration.spotsLeft)} left' : 'Open',
            Icons.person_add_alt_1_outlined,
            AppColors.diningTone.background,
            AppColors.diningTone.foreground,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: collaboration.isOpen
            ? null
            : Border.fromBorderSide(AppBorders.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A showcase project's image, or a small lavender tile with a light bulb
/// when it has none or the image cannot be loaded.
class ProjectImage extends StatelessWidget {
  const ProjectImage({
    super.key,
    required this.project,
    this.borderRadius = BorderRadius.zero,
    this.semanticLabel,
  });

  final Showcase project;
  final BorderRadius borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return CampuslyNetworkImage(
      url: project.imageUrl,
      borderRadius: borderRadius,
      semanticLabel: semanticLabel,
      fallback: const ProjectImageFallback(),
    );
  }
}

/// The tile shown for a project without an image.
class ProjectImageFallback extends StatelessWidget {
  const ProjectImageFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ColoredBox(
        color: AppColors.academicTone.background,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            return Center(
              child: Icon(
                Icons.lightbulb_outline,
                color: AppColors.academicTone.foreground,
                size: side.isFinite
                    ? (side * 0.42).clamp(AppIconSize.md, AppIconSize.hero)
                    : AppIconSize.lg,
              ),
            );
          },
        ),
      ),
    );
  }
}
