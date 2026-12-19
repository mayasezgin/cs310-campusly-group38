import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/collaboration_provider.dart';
import '../state/community_access.dart';
import '../state/showcase_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'collaboration_screen.dart';
import 'community/collaboration_form_screen.dart';
import 'community/showcase_form_screen.dart';
import 'profile/account_flow_screen.dart';
import 'showcase_screen.dart';

/// The two sections of the Community tab.
enum CommunitySection { showcase, collaborate }

/// The Community tab: a "Community" header with a create button for the
/// section shown, the Showcase / Collaborate switch, and the section.
class CommunityDiscoveryScreen extends StatefulWidget {
  const CommunityDiscoveryScreen({
    super.key,
    this.section = CommunitySection.showcase,
    this.sectionRequestId = 0,
  });

  /// The section to show. It is shown when the screen first opens and again
  /// whenever [sectionRequestId] changes, for example when a Home shortcut
  /// asks for it; in between, the student can switch sections freely.
  final CommunitySection section;
  final int sectionRequestId;

  @override
  State<CommunityDiscoveryScreen> createState() =>
      _CommunityDiscoveryScreenState();
}

class _CommunityDiscoveryScreenState extends State<CommunityDiscoveryScreen> {
  late CommunitySection selectedSection = widget.section;

  /// The switch is at most this wide on large screens.
  static const _maxSwitchWidth = 440.0;

  @override
  void didUpdateWidget(covariant CommunityDiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sectionRequestId != oldWidget.sectionRequestId) {
      selectedSection = widget.section;
    }
  }

  /// Opens the form of the section shown, or says why the account can't
  /// post, with the same checks the forms and Firestore rules use.
  void _create() {
    final isShowcase = selectedSection == CommunitySection.showcase;
    final CommunityAccountAware access = isShowcase
        ? context.read<ShowcaseProvider>()
        : context.read<CollaborationProvider>();

    if (access.canPost) {
      isShowcase
          ? ShowcaseFormScreen.open(context)
          : CollaborationFormScreen.open(context);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(access.postBlockedReason ?? ''),
          // A signed-out user can log in from here.
          action: access.account == null
              ? SnackBarAction(
                  label: 'Log in',
                  onPressed: () => AccountFlowScreen.open(context),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final gutter = AppSpacing.pageGutter(MediaQuery.sizeOf(context).width);
    final isShowcase = selectedSection == CommunitySection.showcase;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, AppSpacing.lg, gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The button moves under the title when both don't fit,
                // such as with large text.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Community',
                        style: AppTextStyles.screenTitle(context),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _create,
                      icon: const Icon(Icons.add, size: AppIconSize.md),
                      label: Text(
                        isShowcase ? 'Share Project' : 'Post an Idea',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxSwitchWidth,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<CommunitySection>(
                        segments: const [
                          ButtonSegment(
                            value: CommunitySection.showcase,
                            label: Text('Showcase'),
                            icon: Icon(Icons.lightbulb_outline),
                          ),
                          ButtonSegment(
                            value: CommunitySection.collaborate,
                            label: Text('Collaborate'),
                            icon: Icon(Icons.groups_outlined),
                          ),
                        ],
                        selected: {selectedSection},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) {
                          setState(() => selectedSection = selection.first);
                        },
                        style: ButtonStyle(
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.surface
                                : AppColors.primary,
                          ),
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? AppColors.primary
                                : AppColors.surface,
                          ),
                          side: const WidgetStatePropertyAll(
                            AppBorders.hairline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Both sections stay alive, so each keeps its search, filter and
          // scroll position while the other one is shown.
          Expanded(
            child: IndexedStack(
              index: selectedSection.index,
              children: const [ShowcaseScreen(), CollaborationScreen()],
            ),
          ),
        ],
      ),
    );
  }
}
