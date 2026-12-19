import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/showcase.dart';
import '../repositories/data_exception.dart';
import '../state/showcase_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/campusly_card.dart';
import '../widgets/community_list.dart';
import '../widgets/community_tags.dart';
import 'community/community_widgets.dart';
import 'community/showcase_form_screen.dart';

/// One showcase project: its image, title, creator, description, skills and
/// link. Its creator can edit or delete it from here.
class ShowcaseDetailsScreen extends StatelessWidget {
  const ShowcaseDetailsScreen({super.key, required this.showcaseId});

  final String showcaseId;

  /// The page content is at most this wide on large screens.
  static const _maxContentWidth = 720.0;

  /// The image is 16:9, but never taller than this.
  static const _maxImageHeight = 320.0;

  Future<void> _copyLink(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    showCommunitySnackBar(context, 'Project link copied to clipboard');
  }

  /// Deletes the project after asking, like My Community does.
  Future<void> _delete(BuildContext context, Showcase project) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete project?',
      message:
          '"${project.title}" will be removed from the showcase. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<ShowcaseProvider>().deleteShowcase(project);
    } on DataException catch (e) {
      if (context.mounted) showCommunitySnackBar(context, e.message);
      return;
    }
    if (!context.mounted) return;
    showCommunitySnackBar(context, 'Project deleted.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowcaseProvider>();
    final project = provider.showcaseById(showcaseId);
    final canEdit = project != null && provider.canEdit(project);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        actions: [
          if (canEdit) ...[
            IconButton(
              tooltip: 'Edit project',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  ShowcaseFormScreen.open(context, showcase: project),
            ),
            IconButton(
              tooltip: 'Delete project',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, project),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
      body: provider.isLoading && project == null
          ? const Center(child: CircularProgressIndicator())
          : project == null
          ? _Unavailable(message: provider.errorMessage)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxContentWidth,
                    ),
                    child: _ProjectContent(
                      project: project,
                      onCopyLink: (url) => _copyLink(context, url),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ProjectContent extends StatelessWidget {
  const _ProjectContent({required this.project, required this.onCopyLink});

  final Showcase project;
  final ValueChanged<String> onCopyLink;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final link = project.projectUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (project.imageUrl != null) ...[
          LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: math.min(
                constraints.maxWidth * 9 / 16,
                ShowcaseDetailsScreen._maxImageHeight,
              ),
              child: ProjectImage(
                project: project,
                borderRadius: BorderRadius.circular(AppRadius.hero),
                semanticLabel: 'Image of ${project.title}',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Semantics(
          header: true,
          child: Text(project.title, style: AppTextStyles.screenTitle(context)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            const Icon(
              Icons.person_outline,
              size: AppIconSize.sm,
              color: AppColors.muted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'By ${project.authorName}',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _SectionTitle('About'),
        const SizedBox(height: AppSpacing.sm),
        SelectableText(
          project.description,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.ink,
            height: 1.55,
          ),
        ),
        if (project.tags.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const _SectionTitle('Skills'),
          const SizedBox(height: AppSpacing.sm),
          SkillChips(labels: project.tags),
        ],
        if (link != null) ...[
          const SizedBox(height: AppSpacing.xl),
          const _SectionTitle('Project link'),
          const SizedBox(height: AppSpacing.sm),
          CampuslyCard(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.link,
                        size: AppIconSize.md,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SelectableText(
                        link,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () => onCopyLink(link),
                    icon: const Icon(Icons.copy_outlined, size: AppIconSize.md),
                    label: const Text('Copy project link'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(title, style: AppTextStyles.sectionTitle(context)),
    );
  }
}

/// Shown when the project was removed or could not be loaded.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommunityListMessage(
              icon: Icons.folder_off_outlined,
              title: 'Project unavailable',
              description: message ?? 'This project may have been removed.',
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Showcase'),
            ),
          ],
        ),
      ),
    );
  }
}
