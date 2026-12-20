import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/showcase.dart';
import '../state/showcase_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../widgets/campusly_card.dart';
import '../widgets/campusly_chip.dart';
import '../widgets/campusly_search_field.dart';
import '../widgets/community_list.dart';
import '../widgets/community_tags.dart';
import 'showcase_details_screen.dart';

/// Student Showcase: search, skill filters and a portfolio grid of project
/// cards with their images.
///
/// The Community tab shows it under its own header.
class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key, this.onOpenProject});

  /// Opens a project. Defaults to pushing [ShowcaseDetailsScreen].
  final ValueChanged<Showcase>? onOpenProject;

  /// Narrowest card, at the default text size. Larger text needs wider
  /// cards, so fewer fit side by side.
  static const minCardWidth = 140.0;

  /// How many cards fit side by side in [width]: two on phones, three on
  /// small tablets and four on larger screens, but fewer when the cards
  /// would be narrower than [minCardWidth] at the text size of [textScaler],
  /// down to one column on small phones or with very large text.
  static int columnsFor(double width, TextScaler textScaler) {
    final maxColumns = width >= 900
        ? 4
        : width >= 600
        ? 3
        : 2;
    final textScale = textScaler.scale(14) / 14;
    const gap = AppSpacing.md;
    final fit = ((width + gap) / (minCardWidth * textScale + gap)).floor();
    return fit.clamp(1, maxColumns);
  }

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  String searchQuery = '';
  String? selectedTag;

  void _openProject(Showcase project) {
    if (widget.onOpenProject != null) {
      widget.onOpenProject!(project);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ShowcaseDetailsScreen(showcaseId: project.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowcaseProvider>();
    final projects = provider.showcases;

    // Showcase has tags rather than categories.
    final tags =
        projects
            .expand((project) => project.tags)
            .where((tag) => tag.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final activeTag = tags.contains(selectedTag) ? selectedTag : null;
    final query = searchQuery.trim().toLowerCase();

    final filteredProjects = projects.where((project) {
      final matchesSearch =
          project.title.toLowerCase().contains(query) ||
          project.description.toLowerCase().contains(query) ||
          project.authorName.toLowerCase().contains(query) ||
          project.tags.any((tag) => tag.toLowerCase().contains(query));
      final matchesTag = activeTag == null || project.tags.contains(activeTag);
      return matchesSearch && matchesTag;
    }).toList();

    final gutter = AppSpacing.pageGutter(MediaQuery.sizeOf(context).width);

    return ColoredBox(
      color: AppColors.background,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(gutter, AppSpacing.md, gutter, 0),
            sliver: SliverList.list(
              children: [
                CampuslySearchField(
                  hintText: 'Search projects, creators or skills',
                  onChanged: (value) => setState(() => searchQuery = value),
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  CommunityFilterRow(
                    chips: [
                      CampuslyChip(
                        label: 'All',
                        selected: activeTag == null,
                        tone: AppColors.diningTone,
                        onSelected: (_) => setState(() => selectedTag = null),
                      ),
                      for (final tag in tags)
                        CampuslyChip(
                          label: tag,
                          selected: activeTag == tag,
                          tone: AppColors.diningTone,
                          onSelected: (_) => setState(() => selectedTag = tag),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (provider.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xxl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (provider.hasError)
                  CommunityListMessage(
                    icon: Icons.error_outline,
                    title: 'Could not load projects',
                    description:
                        provider.errorMessage ??
                        'An unexpected error occurred.',
                    onRetry: provider.retry,
                  )
                else if (filteredProjects.isEmpty)
                  CommunityListMessage(
                    icon: Icons.folder_open_outlined,
                    title: projects.isEmpty
                        ? 'No student projects yet'
                        : 'No matching projects',
                    description: projects.isEmpty
                        ? 'Student projects will appear here when they are '
                              'published.'
                        : 'Try another search or skill.',
                  )
                else ...[
                  CommunityCount(count: filteredProjects.length),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpacing.xl),
            sliver: CommunityCardSliver(
              columnCount: (context, width) => ShowcaseScreen.columnsFor(
                width,
                MediaQuery.textScalerOf(context),
              ),
              // Empty while loading or with an error or no matches.
              itemCount: provider.isLoading || provider.hasError
                  ? 0
                  : filteredProjects.length,
              itemBuilder: (context, index) {
                final project = filteredProjects[index];
                return _PortfolioCard(
                  project: project,
                  onTap: () => _openProject(project),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A project in the portfolio grid: its image (or a light bulb tile) across
/// the top at 16:10, then the title, two lines of description, up to two
/// skills and the creator.
class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard({required this.project, required this.onTap});

  final Showcase project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CampuslyCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Cards in a row are equally tall, so the creators line up at the
        // bottom.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The card's rounded corners clip the image.
              AspectRatio(
                aspectRatio: ProjectImage.aspectRatio,
                child: ProjectImage(project: project),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      project.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    if (project.tags.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SkillChips(
                        labels: project.tags,
                        maxShown: 2,
                        singleLine: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: AppIconSize.xs,
                  color: AppColors.muted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    project.authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
                if (project.projectUrl != null)
                  const Icon(
                    Icons.link,
                    size: AppIconSize.xs,
                    color: AppColors.muted,
                    semanticLabel: 'Has a project link',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
