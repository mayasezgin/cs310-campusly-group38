import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/bottom_action_bar.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/primary_button.dart';

/// Shared layout of the Community forms: a titled app bar, the fields, and
/// the submit button in a bar at the bottom.
///
/// The button stays on screen while the fields scroll, and rides above the
/// keyboard while typing. On large screens the form is centered at a
/// readable width.
class CommunityFormScaffold extends StatelessWidget {
  const CommunityFormScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.isSaving,
    this.errorMessage,
  });

  final String title;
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
                      constraints: const BoxConstraints(maxWidth: maxFormWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: fields,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          BottomActionBar(
            maxWidth: maxFormWidth,
            child: Column(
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
        ],
      ),
    );
  }
}
