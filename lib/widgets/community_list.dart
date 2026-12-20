import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import 'campusly_card.dart';

/// How many cards fit side by side in [width] logical pixels.
typedef CardColumnCount = int Function(BuildContext context, double width);

/// Cards in rows of [columnCount] columns, as a sliver whose rows are built
/// as they scroll into view, so a long list stays fast.
///
/// By default there is one column on phones and two side by side from
/// [twoColumnWidth]. Cards side by side are as tall as the tallest one.
class CommunityCardSliver extends StatelessWidget {
  const CommunityCardSliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.columnCount = oneOrTwoColumns,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final CardColumnCount columnCount;

  static const twoColumnWidth = 700.0;

  /// One column, or two from [twoColumnWidth].
  static int oneOrTwoColumns(BuildContext context, double width) =>
      width >= twoColumnWidth ? 2 : 1;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = math.max(
          1,
          columnCount(context, constraints.crossAxisExtent),
        );
        final rows = (itemCount / columns).ceil();
        return SliverList.separated(
          itemCount: rows,
          separatorBuilder: (context, row) =>
              const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, row) {
            if (columns == 1) return itemBuilder(context, row);
            final first = row * columns;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: first + column < itemCount
                          ? itemBuilder(context, first + column)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// A single row of filter chips that scrolls sideways.
class CommunityFilterRow extends StatelessWidget {
  const CommunityFilterRow({super.key, required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            chips[i],
          ],
        ],
      ),
    );
  }
}

/// An empty or error message in a white card, with an optional retry.
class CommunityListMessage extends StatelessWidget {
  const CommunityListMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return CampuslyCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Icon(icon, size: AppIconSize.xl, color: AppColors.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            description,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ],
      ),
    );
  }
}

/// "3 projects", above a list.
class CommunityCount extends StatelessWidget {
  const CommunityCount({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$count ${count == 1 ? 'project' : 'projects'}',
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: AppColors.muted),
    );
  }
}
