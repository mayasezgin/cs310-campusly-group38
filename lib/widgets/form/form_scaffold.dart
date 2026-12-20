import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../bottom_action_bar.dart';
import '../primary_button.dart';
import 'form_error_banner.dart';

/// Shared layout of the Campusly forms (events, projects and
/// collaborations): a titled app bar, an optional [intro] line, the fields,
/// and the submit button in a bar at the bottom.
///
/// The button stays on screen while the fields scroll, and rides above the
/// keyboard while typing. On large screens the form is centered at a
/// readable width.
class FormScaffold extends StatelessWidget {
  const FormScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.isSaving,
    this.intro,
    this.errorMessage,
  });

  final String title;

  /// A short line above the fields, such as which fields are optional.
  final String? intro;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final String submitLabel;
  final VoidCallback onSubmit;
  final bool isSaving;

  /// Error from saving, for example no connection.
  final String? errorMessage;

  /// The form is at most this wide on large screens.
  static const maxFormWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final error = errorMessage;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        title: Text(title),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: formKey,
              // Clear of a notch in landscape; the bar below handles the
              // bottom.
              child: SafeArea(
                top: false,
                bottom: false,
                child: Scrollbar(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.sm,
                      AppSpacing.page,
                      AppSpacing.sm,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: maxFormWidth,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (intro case final intro?) ...[
                              Text(
                                intro,
                                style: AppTextStyles.caption(
                                  context,
                                )?.copyWith(color: AppColors.muted),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            ...fields,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      // In the bottom bar slot, lifted above the keyboard, so feedback
      // messages float above the submit button instead of covering it.
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BottomActionBar(
          maxWidth: maxFormWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) FormErrorBanner(message: error),
              PrimaryButton(
                label: submitLabel,
                onPressed: onSubmit,
                isLoading: isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
