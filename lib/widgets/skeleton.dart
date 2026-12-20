import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

/// Placeholder shapes shown while content loads, laid out like the content
/// they stand for, so the page barely moves when the content arrives.
///
/// Wrap each group of placeholders in one [SkeletonPulse]. It fades them
/// gently in and out, reads them to screen readers as one "Loading" label,
/// and keeps still when the system asks for reduced motion. The fade runs
/// on a ticker, so it pauses while its page or tab is hidden and stops when
/// the placeholders are removed.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.label, required this.child});

  /// What is loading, read by screen readers, such as "Loading events".
  final String label;

  final Widget child;

  /// One fade, from full to faint or back.
  static const duration = Duration(milliseconds: 900);

  /// The faintest the placeholders get.
  static const minOpacity = 0.45;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SkeletonPulse.duration,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 1,
    end: SkeletonPulse.minOpacity,
  ).animate(_curve);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: widget.label,
      child: ExcludeSemantics(
        child: FadeTransition(opacity: _opacity, child: widget.child),
      ),
    );
  }
}

/// A rounded placeholder block, for an image, an icon or a chip.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    super.key,
    this.width,
    this.height,
    this.radius = AppRadius.md,
    this.color = SkeletonBlock.defaultColor,
  });

  final double? width;
  final double? height;
  final double radius;
  final Color color;

  /// Placeholder color on white cards and on the page background.
  static const defaultColor = AppColors.line;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// A bar standing for one line of text in [style].
///
/// It is exactly as tall as that line at the current text size, so the text
/// takes its place without moving anything. The bar covers [widthFactor] of
/// the available width, so it needs a parent with a bounded width.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    super.key,
    this.style,
    this.widthFactor = 1,
    this.color = SkeletonBlock.defaultColor,
  });

  final TextStyle? style;
  final double widthFactor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Stack(
        children: [
          // An invisible line of text gives the bar the line's height.
          SizedBox(
            width: double.infinity,
            child: Opacity(
              opacity: 0,
              child: Text('\u200B', style: style, maxLines: 1),
            ),
          ),
          Positioned.fill(
            child: FractionallySizedBox(
              heightFactor: 0.7,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.badge / 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [count] placeholders from [builder], with [spacing] between them.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    required this.label,
    required this.builder,
    this.count = 3,
    this.spacing = AppSpacing.md,
  });

  final String label;
  final WidgetBuilder builder;
  final int count;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            builder(context),
          ],
        ],
      ),
    );
  }
}

/// A white list card of placeholder lines: a title, two lines of text, a
/// row of chips and a footer, like the Community and request cards.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.chips = true, this.footer = true});

  final bool chips;
  final bool footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(style: textTheme.titleSmall, widthFactor: 0.6),
            const SizedBox(height: 2),
            SkeletonLine(style: textTheme.bodySmall),
            SkeletonLine(style: textTheme.bodySmall, widthFactor: 0.75),
            if (chips) ...[
              const SizedBox(height: AppSpacing.sm),
              const Row(
                children: [
                  SkeletonBlock(width: 64, height: 26, radius: AppRadius.pill),
                  SizedBox(width: AppSpacing.xs + 2),
                  SkeletonBlock(width: 80, height: 26, radius: AppRadius.pill),
                ],
              ),
            ],
            if (footer) ...[
              const SizedBox(height: AppSpacing.md),
              SkeletonLine(style: textTheme.labelMedium, widthFactor: 0.35),
            ],
          ],
        ),
      ),
    );
  }
}
