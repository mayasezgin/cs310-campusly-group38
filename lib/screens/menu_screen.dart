import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/menu.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_labels.dart';
import '../widgets/empty_state.dart';
import '../widgets/skeleton.dart';

/// Loads the menus from [from] to [to] (inclusive calendar days).
typedef MenuRangeLoader =
    Stream<List<Menu>> Function(DateTime from, DateTime to);

/// The Dining tab: a seven-day date strip, a calendar for later days, and
/// the lunch and dinner menus of the selected day.
///
/// The week from today comes in through [menus], [isLoading], [loadError]
/// and [onRetry], from `MenuProvider`. A day picked on the calendar after
/// that week shows its own seven days, loaded with [loadMenus].
class MenuScreen extends StatefulWidget {
  const MenuScreen({
    super.key,
    this.menus = const [],
    this.isLoading = false,
    this.loadError,
    this.onRetry,
    this.loadMenus,
    this.now,
  });

  /// Menus for today and the next six days.
  final List<Menu> menus;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;

  /// Loads the menus of a later week picked on the calendar. When null, the
  /// screen looks for those days in [menus].
  final MenuRangeLoader? loadMenus;

  /// The current time, for "today". Defaults to now.
  final DateTime? now;

  /// Days in the date strip.
  static const daysShown = 7;

  /// How far ahead the calendar goes.
  static const calendarDaysAhead = 365;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  /// The day shown, as a local date without a time.
  DateTime? _selected;

  /// How many weeks after the current one the strip shows. Week 0 starts
  /// today and comes from the widget; later weeks are loaded on demand.
  int _week = 0;

  /// The menus of [_week] when it is not 0.
  Stream<List<Menu>>? _weekMenus;

  /// Panels side by side when the content is at least this wide.
  static const _twoColumnWidth = 680.0;

  DateTime get _today {
    final now = widget.now ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// Whole days from [from] to [to], ignoring daylight saving changes.
  int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  DateTime _weekStart(int week) =>
      _addDays(_today, week * MenuScreen.daysShown);

  /// Shows [day], moving the strip to the week that contains it.
  void _select(DateTime day) {
    final week = math.max(0, _daysBetween(_today, day)) ~/ MenuScreen.daysShown;
    setState(() {
      _selected = day;
      if (week != _week) {
        _week = week;
        _weekMenus = week == 0 ? null : _loadWeek(week);
      }
    });
  }

  Stream<List<Menu>>? _loadWeek(int week) {
    final start = _weekStart(week);
    return widget.loadMenus?.call(
      start,
      _addDays(start, MenuScreen.daysShown - 1),
    );
  }

  void _retryWeek() => setState(() => _weekMenus = _loadWeek(_week));

  Future<void> _pickDate(DateTime selected) async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: today,
      lastDate: _addDays(today, MenuScreen.calendarDaysAhead),
      helpText: 'Choose a menu date',
    );
    if (picked != null && mounted) {
      _select(DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    var selected = _selected ?? today;
    // A day that has passed while the app was open is no longer offered.
    if (selected.isBefore(today)) selected = today;
    final weekStart = _weekStart(_week);
    final days = [
      for (var i = 0; i < MenuScreen.daysShown; i++) _addDays(weekStart, i),
    ];

    final width = MediaQuery.sizeOf(context).width;

    return ColoredBox(
      color: AppColors.background,
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.pageGutter(width),
          vertical: AppSpacing.lg,
        ),
        children: [
          _Header(onPickDate: () => _pickDate(selected)),
          const SizedBox(height: AppSpacing.md),
          // On tablets the days keep a phone-like width.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _DateStrip.maxWidth),
              child: _DateStrip(
                days: days,
                today: today,
                selected: selected,
                onSelected: _select,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    dayHeadingLabel(selected, currentYear: today.year),
                    style: AppTextStyles.sectionTitle(context),
                  ),
                ),
              ),
              if (selected != today)
                TextButton(
                  onPressed: () => _select(today),
                  child: const Text('Today'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _week == 0 || _weekMenus == null
              ? _content(
                  selected,
                  menus: widget.menus,
                  isLoading: _week == 0 && widget.isLoading,
                  loadError: _week == 0 ? widget.loadError : null,
                  onRetry: widget.onRetry,
                )
              : StreamBuilder<List<Menu>>(
                  stream: _weekMenus,
                  builder: (context, snapshot) => _content(
                    selected,
                    menus: snapshot.data ?? const [],
                    isLoading:
                        !snapshot.hasData &&
                        !snapshot.hasError &&
                        snapshot.connectionState != ConnectionState.done,
                    loadError: snapshot.hasError ? '${snapshot.error}' : null,
                    onRetry: _retryWeek,
                  ),
                ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  /// The menu of [day], or the loading or error state.
  Widget _content(
    DateTime day, {
    required List<Menu> menus,
    required bool isLoading,
    required String? loadError,
    required VoidCallback? onRetry,
  }) {
    if (isLoading) {
      // The two panels keep their place, with placeholder dishes.
      return _mealLayout(
        const _MealPanel.loading(
          meal: 'Lunch',
          icon: Icons.wb_sunny_outlined,
          tone: AppColors.diningTone,
        ),
        const _MealPanel.loading(
          meal: 'Dinner',
          icon: Icons.nightlight_outlined,
          tone: AppColors.academicTone,
        ),
      );
    }
    if (loadError != null) {
      return EmptyState.error(
        title: 'Could not load the cafeteria menu',
        message: loadError,
        onRetry: onRetry,
      );
    }

    Menu? menu;
    for (final candidate in menus) {
      if (DateUtils.isSameDay(candidate.date, day)) {
        menu = candidate;
        break;
      }
    }

    final lunch = _MealPanel(
      meal: 'Lunch',
      icon: Icons.wb_sunny_outlined,
      tone: AppColors.diningTone,
      items: menu?.lunch ?? const [],
    );
    final dinner = _MealPanel(
      meal: 'Dinner',
      icon: Icons.nightlight_outlined,
      tone: AppColors.academicTone,
      items: menu?.dinner ?? const [],
    );

    return _mealLayout(lunch, dinner);
  }

  /// Lunch and dinner side by side on wide screens, one above the other on
  /// phones.
  Widget _mealLayout(Widget lunch, Widget dinner) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= _twoColumnWidth) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: lunch),
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: dinner),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          lunch,
          const SizedBox(height: AppSpacing.lg),
          dinner,
        ],
      );
    },
  );
}

/// "Dining" and the calendar button.
class _Header extends StatelessWidget {
  const _Header({required this.onPickDate});

  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text('Dining', style: AppTextStyles.screenTitle(context)),
          ),
        ),
        IconButton(
          tooltip: 'Choose a date',
          onPressed: onPickDate,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            side: AppBorders.hairline,
            fixedSize: const Size.square(AppSizes.control),
          ),
          icon: const Icon(Icons.calendar_month_outlined, size: AppIconSize.lg),
        ),
      ],
    );
  }
}

/// Seven days in one white bar. The days share the width when they fit,
/// and scroll sideways on narrow screens and with large text.
class _DateStrip extends StatefulWidget {
  const _DateStrip({
    required this.days,
    required this.today,
    required this.selected,
    required this.onSelected,
  });

  final List<DateTime> days;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  /// Days are never narrower than a comfortable touch target.
  static const minDayWidth = 44.0;

  /// Space around the days inside the bar.
  static const inset = AppSpacing.xs;

  /// The widest the bar gets.
  static const maxWidth = 520.0;

  @override
  State<_DateStrip> createState() => _DateStripState();
}

class _DateStripState extends State<_DateStrip> {
  final _scroll = ScrollController();

  /// The width of a day while the days scroll.
  double _scrollingDayWidth = _DateStrip.minDayWidth;

  @override
  void didUpdateWidget(covariant _DateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(widget.selected, oldWidget.selected)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelected());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// When the days scroll, brings the selected day into the middle.
  void _centerSelected() {
    if (!mounted || !_scroll.hasClients) return;
    final index = widget.days.indexWhere(
      (day) => DateUtils.isSameDay(day, widget.selected),
    );
    if (index < 0) return;
    final position = _scroll.position;
    final target =
        index * _scrollingDayWidth -
        (position.viewportDimension - _scrollingDayWidth) / 2;
    _scroll.animateTo(
      target.clamp(0, position.maxScrollExtent),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Room for "Wed" and "28" at the current text size.
    final neededWidth = math.max(
      _DateStrip.minDayWidth,
      MediaQuery.textScalerOf(context).scale(32) + AppSpacing.sm,
    );

    Widget day(DateTime date) => _Day(
      date: date,
      isToday: DateUtils.isSameDay(date, widget.today),
      isSelected: DateUtils.isSameDay(date, widget.selected),
      onTap: () => widget.onSelected(date),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.fromBorderSide(AppBorders.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_DateStrip.inset),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shared = constraints.maxWidth / widget.days.length;
            if (shared >= neededWidth) {
              return Row(
                children: [
                  for (final date in widget.days) Expanded(child: day(date)),
                ],
              );
            }
            _scrollingDayWidth = neededWidth;
            return SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final date in widget.days)
                    SizedBox(width: neededWidth, child: day(date)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One day in the strip: the weekday above the day of the month. The
/// selected day is dark green with a lime number; today has a dot.
class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dayLabel = dayHeadingLabel(date, currentYear: date.year);

    return Semantics(
      button: true,
      selected: isSelected,
      label: isToday ? 'Today, $dayLabel' : dayLabel,
      excludeSemantics: true,
      child: Material(
        color: isSelected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _FitText(
                    weekdayShortLabel(date),
                    style: textTheme.labelSmall?.copyWith(
                      color: isSelected
                          ? AppColors.onPrimaryMuted
                          : AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _FitText(
                    '${date.day}',
                    style: textTheme.titleMedium?.copyWith(
                      color: isSelected ? AppColors.accent : AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  // Always there, so every day has the same height.
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: !isToday
                          ? Colors.transparent
                          : isSelected
                          ? AppColors.accent
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of text that shrinks instead of overflowing a narrow day.
class _FitText extends StatelessWidget {
  const _FitText(this.text, {required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, style: style),
    );
  }
}

/// Lunch or dinner: a tinted panel with one white list of dishes.
class _MealPanel extends StatelessWidget {
  const _MealPanel({
    required this.meal,
    required this.icon,
    required this.tone,
    required this.items,
  }) : isLoading = false;

  /// The panel with placeholder dishes, while the menu loads.
  const _MealPanel.loading({
    required this.meal,
    required this.icon,
    required this.tone,
  }) : items = const [],
       isLoading = true;

  final String meal;
  final IconData icon;
  final CategoryTone tone;
  final List<MenuItem> items;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(icon, color: tone.foreground, size: AppIconSize.md),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        meal,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: isLoading
                  // Only the dishes pulse; the meal header is real.
                  ? SkeletonPulse(
                      label: 'Loading ${meal.toLowerCase()} menu',
                      child: const Column(
                        children: [
                          _DishRowSkeleton(),
                          _DishDivider(),
                          _DishRowSkeleton(),
                          _DishDivider(),
                          _DishRowSkeleton(),
                        ],
                      ),
                    )
                  : items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'No ${meal.toLowerCase()} menu published for this '
                        'day.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const _DishDivider(),
                          _DishRow(item: items[i]),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A dish: its category on the left and its name on the right. On narrow
/// rows, such as with very large text, the category goes above the name.
class _DishRow extends StatelessWidget {
  const _DishRow({required this.item});

  final MenuItem item;

  /// Rows narrower than this, at the current text size, stack the texts.
  static const _sideBySideWidth = 200.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = Text(
      item.category,
      style: textTheme.labelMedium?.copyWith(
        color: AppColors.muted,
        fontWeight: FontWeight.w600,
      ),
    );
    final name = Text(
      item.name,
      style: textTheme.bodyMedium?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
    );

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            if (constraints.maxWidth / scale < _sideBySideWidth) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [category, const SizedBox(height: 2), name],
              );
            }
            return Row(
              // The smaller category text lines up with the dish name.
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(flex: 2, child: category),
                const SizedBox(width: AppSpacing.md),
                Expanded(flex: 3, child: name),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The thin line between dishes.
class _DishDivider extends StatelessWidget {
  const _DishDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    thickness: 1,
    indent: AppSpacing.lg,
    endIndent: AppSpacing.lg,
    color: AppColors.line,
  );
}

/// A placeholder for a [_DishRow]: the category and the dish name.
class _DishRowSkeleton extends StatelessWidget {
  const _DishRowSkeleton();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: SkeletonLine(style: textTheme.labelMedium, widthFactor: 0.6),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: SkeletonLine(style: textTheme.bodyMedium, widthFactor: 0.8),
          ),
        ],
      ),
    );
  }
}
