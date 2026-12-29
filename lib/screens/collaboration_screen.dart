import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collaboration.dart';
import '../state/collaboration_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../widgets/campusly_card.dart';
import '../widgets/campusly_chip.dart';
import '../widgets/campusly_search_field.dart';
import '../widgets/community_list.dart';
import '../widgets/community_tags.dart';
import '../widgets/empty_state.dart';
import '../widgets/skeleton.dart';
import 'collaboration_details_screen.dart';

/// Project Collaboration: search, the Open and All projects filters, and
/// compact cards for each project.
///
/// The Community tab shows it under its own header.
class CollaborationScreen extends StatefulWidget {
  const CollaborationScreen({super.key, this.onOpenCollaboration});

  /// Opens a project. Defaults to pushing [CollaborationDetailsScreen].
  final ValueChanged<Collaboration>? onOpenCollaboration;

  @override
  State<CollaborationScreen> createState() => _CollaborationScreenState();
}

class _CollaborationScreenState extends State<CollaborationScreen> {
  String searchQuery = '';
  bool onlyOpen = true;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => searchQuery = '');
  }

  void _openCollaboration(Collaboration project) {
    if (widget.onOpenCollaboration != null) {
      widget.onOpenCollaboration!(project);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollaborationDetailsScreen(collaborationId: project.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollaborationProvider>();

    final projects = onlyOpen
        ? provider.openCollaborations
        : provider.collaborations;

    final query = searchQuery.trim().toLowerCase();

    bool matchesSearch(Collaboration project) =>
        project.title.toLowerCase().contains(query) ||
        project.description.toLowerCase().contains(query) ||
        project.ownerName.toLowerCase().contains(query) ||
        project.skills.any((skill) => skill.toLowerCase().contains(query));

    final filteredProjects = projects.where(matchesSearch).toList();
    // A search result might exist but be hidden by the default Open filter.
    final hasHiddenSearchMatches =
        onlyOpen &&
        query.isNotEmpty &&
        filteredProjects.isEmpty &&
        provider.collaborations.any(matchesSearch);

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
                  controller: _searchController,
                  hintText: 'Search projects, owners or skills',
                  onChanged: (value) => setState(() => searchQuery = value),
                ),
                const SizedBox(height: AppSpacing.md),
                CommunityFilterRow(
                  chips: [
                    CampuslyChip(
                      label: 'Open',
                      selected: onlyOpen,
                      tone: AppColors.diningTone,
                      onSelected: (_) => setState(() => onlyOpen = true),
                    ),
                    CampuslyChip(
                      label: 'All projects',
                      selected: !onlyOpen,
                      tone: AppColors.diningTone,
                      onSelected: (_) => setState(() => onlyOpen = false),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (provider.isLoading)
                  SkeletonList(
                    label: 'Loading collaborations',
                    builder: (_) => const SkeletonCard(),
                  )
                else if (provider.hasError)
                  EmptyState.error(
                    title: 'Could not load collaborations',
                    message: provider.errorMessage ?? 'Something went wrong.',
                    onRetry: provider.retry,
                  )
                else if (provider.collaborations.isEmpty)
                  // Post an Idea, in the Community header, adds one.
                  const EmptyState(
                    icon: Icons.groups_outlined,
                    tone: AppColors.academicTone,
                    title: 'No collaborations yet',
                    message:
                        'New opportunities will appear here when students '
                        'publish them.',
                  )
                else if (filteredProjects.isEmpty && query.isEmpty)
                  // Only the Open filter hides them.
                  EmptyState.noResults(
                    title: 'No open opportunities',
                    message:
                        'Every team is full or closed right now. Browse all '
                        'projects to see them.',
                    clearLabel: 'Browse all projects',
                    onClear: () => setState(() => onlyOpen = false),
                  )
                else if (filteredProjects.isEmpty)
                  EmptyState.noResults(
                    title: 'No matching projects',
                    message: onlyOpen
                        ? 'No open project matches "${searchQuery.trim()}". '
                              'Try another search or browse all projects.'
                        : 'No project matches "${searchQuery.trim()}". Try '
                              'another search.',
                    clearLabel: hasHiddenSearchMatches
                        ? 'Browse all projects'
                        : 'Clear search',
                    onClear: hasHiddenSearchMatches
                        ? () => setState(() => onlyOpen = false)
                        : _clearSearch,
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
              // Empty while loading or with an error or no matches.
              itemCount: provider.isLoading || provider.hasError
                  ? 0
                  : filteredProjects.length,
              itemBuilder: (context, index) {
                final project = filteredProjects[index];
                return _CollaborationCard(
                  project: project,
                  onTap: () => _openCollaboration(project),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A project: title, two lines of description, up to three skills, the
/// owner and its availability.
class _CollaborationCard extends StatelessWidget {
  const _CollaborationCard({required this.project, required this.onTap});

  final Collaboration project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CampuslyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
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
          const SizedBox(height: 2),
          Text(
            project.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          if (project.skills.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SkillChips(labels: project.skills, maxShown: 3),
          ],
          const SizedBox(height: AppSpacing.md),
          // With large text the label moves under the owner.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: AppIconSize.xs,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      project.ownerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              CollaborationStatusPill(collaboration: project),
            ],
          ),
        ],
      ),
    );
  }
}
