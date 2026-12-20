import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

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
