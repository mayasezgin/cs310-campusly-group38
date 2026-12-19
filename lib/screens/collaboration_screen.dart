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

    final filteredProjects = projects.where((project) {
      return project.title.toLowerCase().contains(query) ||
          project.description.toLowerCase().contains(query) ||
          project.ownerName.toLowerCase().contains(query) ||
          project.skills.any((skill) => skill.toLowerCase().contains(query));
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
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xxl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (provider.hasError)
                  CommunityListMessage(
                    icon: Icons.error_outline,
                    title: 'Could not load collaborations',
                    description:
                        provider.errorMessage ?? 'Something went wrong.',
                    onRetry: provider.retry,
                  )
                else if (filteredProjects.isEmpty)
                  CommunityListMessage(
                    icon: Icons.groups_outlined,
                    title: provider.collaborations.isEmpty
                        ? 'No collaborations yet'
                        : onlyOpen && query.isEmpty
                        ? 'No open opportunities'
                        : 'No matching projects',
                    description: provider.collaborations.isEmpty
                        ? 'New opportunities will appear here when students '
                              'publish them.'
                        : 'Try another search or browse all projects.',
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
