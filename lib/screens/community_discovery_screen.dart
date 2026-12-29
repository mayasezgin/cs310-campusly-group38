import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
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
import '../widgets/feedback_snack_bar.dart';
import '../widgets/cached_data_notice.dart';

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
  PreferencesService? _preferences;
  bool _sectionChanged = false;

  @override
  void initState() {
    super.initState();
    _restoreCommunitySection();
  }

  Future<void> _restoreCommunitySection() async {
    final preferences = await PreferencesService.load();
    if (!mounted) return;
    _preferences = preferences;

    // Explicit user choices and Home shortcuts take priority over storage.
    if (_sectionChanged || widget.sectionRequestId != 0) {
      if (preferences != null) {
        await preferences.writeSelectedCommunitySection(selectedSection.name);
      }
      return;
    }

    final saved = preferences?.readSelectedCommunitySection();
    final section = CommunitySection.values.asNameMap()[saved];
    if (section != null && section != selectedSection) {
      setState(() => selectedSection = section);
    }
  }

  void _selectCommunitySection(CommunitySection section) {
    _sectionChanged = true;
    setState(() => selectedSection = section);
    final preferences = _preferences;
    if (preferences != null) {
      unawaited(preferences.writeSelectedCommunitySection(section.name));
    }
  }

  /// The switch is at most this wide on large screens.
  static const _maxSwitchWidth = 440.0;

  @override
  void didUpdateWidget(covariant CommunityDiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sectionRequestId != oldWidget.sectionRequestId) {
      _sectionChanged = true;
      selectedSection = widget.section;
      final preferences = _preferences;
      if (preferences != null) {
        unawaited(
          preferences.writeSelectedCommunitySection(selectedSection.name),
        );
      }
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

    final signedOut = access.account == null;
    showFeedback(
      context,
      access.postBlockedReason ?? '',
      kind: FeedbackKind.warning,
      // A signed-out user can log in from here.
      actionLabel: signedOut ? 'Log in' : null,
      onAction: signedOut ? () => AccountFlowScreen.open(context) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gutter = AppSpacing.pageGutter(MediaQuery.sizeOf(context).width);
    final isShowcase = selectedSection == CommunitySection.showcase;
    final showcaseIsFromCache = context.select<ShowcaseProvider, bool>(
      (provider) => provider.isFromCache,
    );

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
                          _selectCommunitySection(selection.first);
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
          if (isShowcase && showcaseIsFromCache)
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.sm,
                gutter,
                AppSpacing.sm,
              ),
              child: CachedDataNotice(
                isStale: showcaseIsFromCache,
                onRetry: context.read<ShowcaseProvider>().retry,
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
