import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/collaboration.dart';
import '../models/collaboration_request.dart';
import '../models/showcase.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import 'campusly_card.dart';
import 'campusly_network_image.dart';

/// Skills or tags as small mint chips that wrap onto new lines.
///
/// With [maxShown], the rest are counted in a "+2" chip, for compact cards.
/// With [singleLine], the chips stay on one line: those that don't fit are
/// added to the count, and a first skill too long for the line is shortened.
class SkillChips extends StatelessWidget {
  const SkillChips({
    super.key,
    required this.labels,
    this.maxShown,
    this.singleLine = false,
  });

  final List<String> labels;
  final int? maxShown;
  final bool singleLine;

  static const _spacing = AppSpacing.xs + 2;

  @override
  Widget build(BuildContext context) {
    final max = maxShown;
    final shown = max == null || labels.length <= max
        ? labels
        : labels.take(max).toList();

    if (singleLine && shown.isNotEmpty) {
      // For each number of chips that may fit, the count of the rest.
      final rest = [
        for (var count = 1; count <= shown.length; count++)
          labels.length - count,
      ];
      return _ChipLine(
        spacing: _spacing,
        hasCount: [for (final n in rest) n > 0],
        children: [
          for (final label in shown) _Chip(label: label, singleLine: true),
          for (final n in rest)
            n > 0 ? _MoreChip(count: n) : const SizedBox.shrink(),
        ],
      );
    }

    final hidden = labels.length - shown.length;
    return Wrap(
      spacing: _spacing,
      runSpacing: _spacing,
      children: [
        for (final label in shown) _Chip(label: label),
        if (hidden > 0) _MoreChip(count: hidden),
      ],
    );
  }
}

/// "+2", read as "2 more".
class _MoreChip extends StatelessWidget {
  const _MoreChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count more',
      excludeSemantics: true,
      child: _Chip(label: '+$count'),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.singleLine = false});

  final String label;

  /// Shortens the label with "…" instead of wrapping it.
  final bool singleLine;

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
          maxLines: singleLine ? 1 : null,
          softWrap: !singleLine,
          overflow: singleLine ? TextOverflow.ellipsis : null,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.diningTone.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Chips on one line. The children are the n skill chips, then n count
/// chips: the i-th is the count shown with i + 1 skills, or an empty box
/// when [hasCount] says no skills are left over.
///
/// Shows as many skills as fit with their count, or else the first skill
/// shortened to leave room for its count.
class _ChipLine extends MultiChildRenderObjectWidget {
  const _ChipLine({
    required this.spacing,
    required this.hasCount,
    required super.children,
  });

  final double spacing;
  final List<bool> hasCount;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderChipLine(spacing: spacing, hasCount: hasCount);

  @override
  void updateRenderObject(BuildContext context, _RenderChipLine renderObject) {
    renderObject
      ..spacing = spacing
      ..hasCount = hasCount;
  }
}

class _ChipLineParentData extends ContainerBoxParentData<RenderBox> {
  bool visible = false;
}

class _RenderChipLine extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ChipLineParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ChipLineParentData> {
  _RenderChipLine({required double spacing, required List<bool> hasCount})
    : _spacing = spacing,
      _hasCount = hasCount;

  double _spacing;
  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  List<bool> _hasCount;
  set hasCount(List<bool> value) {
    if (listEquals(value, _hasCount)) return;
    _hasCount = value;
    markNeedsLayout();
  }

  int get _skillCount => _hasCount.length;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ChipLineParentData) {
      child.parentData = _ChipLineParentData();
    }
  }

  List<RenderBox> get _children {
    final result = <RenderBox>[];
    var child = firstChild;
    while (child != null) {
      result.add(child);
      child = childAfter(child);
    }
    return result;
  }

  /// Lays out the line in [maxWidth] with [layoutChild], and returns the
  /// visible children with their sizes, left to right.
  List<(RenderBox, Size)> _arrange(double maxWidth, ChildLayouter layoutChild) {
    final children = _children;
    if (children.length < _skillCount * 2) return const [];
    final skills = children.sublist(0, _skillCount);
    final counts = children.sublist(_skillCount);
    final loose = BoxConstraints(maxWidth: maxWidth);
    final skillSizes = [for (final c in skills) layoutChild(c, loose)];

    // The most skills that fit with the count of the rest.
    for (var shown = _skillCount; shown >= 1; shown--) {
      var width = (shown - 1) * _spacing;
      for (var i = 0; i < shown; i++) {
        width += skillSizes[i].width;
      }
      Size? countSize;
      if (_hasCount[shown - 1]) {
        countSize = layoutChild(counts[shown - 1], loose);
        width += _spacing + countSize.width;
      }
      if (width <= maxWidth) {
        return [
          for (var i = 0; i < shown; i++) (skills[i], skillSizes[i]),
          if (countSize != null) (counts[shown - 1], countSize),
        ];
      }
    }

    // Not even one: shorten the first skill to leave room for its count.
    Size? countSize;
    var room = maxWidth;
    if (_hasCount[0]) {
      countSize = layoutChild(counts[0], loose);
      room = math.max(0, maxWidth - _spacing - countSize.width);
    }
    final first = layoutChild(skills[0], BoxConstraints(maxWidth: room));
    return [(skills[0], first), if (countSize != null) (counts[0], countSize)];
  }

  Size _sizeFor(List<(RenderBox, Size)> line, BoxConstraints constraints) {
    var width = 0.0;
    var height = 0.0;
    for (final (i, (_, size)) in line.indexed) {
      width += size.width + (i > 0 ? _spacing : 0);
      height = math.max(height, size.height);
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _sizeFor(
    _arrange(constraints.maxWidth, ChildLayoutHelper.dryLayoutChild),
    constraints,
  );

  @override
  void performLayout() {
    // Every child gets a size, including those kept aside.
    final loose = BoxConstraints(maxWidth: constraints.maxWidth);
    for (final child in _children) {
      (child.parentData! as _ChipLineParentData).visible = false;
      child.layout(loose, parentUsesSize: true);
    }
    final line = _arrange(constraints.maxWidth, ChildLayoutHelper.layoutChild);
    size = _sizeFor(line, constraints);
    var x = 0.0;
    for (final (child, childSize) in line) {
      (child.parentData! as _ChipLineParentData)
        ..visible = true
        ..offset = Offset(x, (size.height - childSize.height) / 2);
      x += childSize.width + _spacing;
    }
  }

  double _height(double Function(RenderBox child) heightOf) {
    var height = 0.0;
    for (final child in _children) {
      height = math.max(height, heightOf(child));
    }
    return height;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height((child) => child.getMinIntrinsicHeight(double.infinity));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height((child) => child.getMaxIntrinsicHeight(double.infinity));

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) {
    final children = _children;
    if (children.length < _skillCount * 2) return 0;
    var width = 0.0;
    for (var i = 0; i < _skillCount; i++) {
      width +=
          children[i].getMaxIntrinsicWidth(height) + (i > 0 ? _spacing : 0);
    }
    if (_hasCount.last) {
      width += _spacing + children.last.getMaxIntrinsicWidth(height);
    }
    return width;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _children) {
      final parentData = child.parentData! as _ChipLineParentData;
      if (parentData.visible) {
        context.paintChild(child, offset + parentData.offset);
      }
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _children.reversed) {
      final parentData = child.parentData! as _ChipLineParentData;
      if (!parentData.visible) continue;
      final hit = result.addWithPaintOffset(
        offset: parentData.offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (final child in _children) {
      if ((child.parentData! as _ChipLineParentData).visible) visitor(child);
    }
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

    return StatusLabel(
      icon: icon,
      label: label,
      background: background,
      foreground: foreground,
      bordered: !collaboration.isOpen,
    );
  }
}

/// A join request's status: "Pending", "Accepted" or "Declined", in the
/// same colors everywhere.
class RequestStatusPill extends StatelessWidget {
  const RequestStatusPill({super.key, required this.status});

  final CollaborationRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, tone) = switch (status) {
      CollaborationRequestStatus.pending => (
        'Pending',
        Icons.schedule_outlined,
        AppColors.noticesTone,
      ),
      CollaborationRequestStatus.accepted => (
        'Accepted',
        Icons.check_circle_outline,
        AppColors.diningTone,
      ),
      CollaborationRequestStatus.declined => (
        'Declined',
        Icons.cancel_outlined,
        AppColors.socialTone,
      ),
    };
    return StatusLabel(
      icon: icon,
      label: label,
      background: tone.background,
      foreground: tone.foreground,
    );
  }
}

/// A small rounded label with an icon, for statuses.
class StatusLabel extends StatelessWidget {
  const StatusLabel({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.bordered = false,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  /// Adds a thin line around pale labels, such as "Closed".
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: bordered ? Border.fromBorderSide(AppBorders.hairline) : null,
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

/// How many of a collaboration's spots are filled, as text and a bar, and
/// how many are left.
class TeamCapacityCard extends StatelessWidget {
  const TeamCapacityCard({super.key, required this.collaboration});

  final Collaboration collaboration;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filled = collaboration.collaboratorIds.length;
    final max = collaboration.maxCollaborators;
    final accepting = collaboration.isOpen && !collaboration.isFull;

    return CampuslyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$filled of $max ${max == 1 ? 'spot' : 'spots'} filled',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: max == 0 ? 0 : (filled / max).clamp(0.0, 1.0),
            backgroundColor: AppColors.line,
            color: AppColors.primary,
            minHeight: 8,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            semanticsLabel: 'Team capacity',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            accepting
                ? '${CollaborationStatusPill.spots(collaboration.spotsLeft)} '
                      'available'
                : 'Not accepting new teammates.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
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

  /// Width to height of project images on cards: 16:10.
  static const aspectRatio = 16 / 10;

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
