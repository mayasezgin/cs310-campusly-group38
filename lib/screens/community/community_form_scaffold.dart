import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/primary_button.dart';

/// Shared layout of the Community forms: a titled app bar, a scrolling form
/// and a submit button pinned to the bottom.
class CommunityFormScaffold extends StatelessWidget {
  const CommunityFormScaffold({
    super.key,
    required this.title,
    required this.eyebrow,
    required this.hint,
    required this.formKey,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.isSaving,
    this.errorMessage,
  });

  final String title;
  final String eyebrow;
  final String hint;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final String submitLabel;
  final VoidCallback onSubmit;
  final bool isSaving;

  /// Error from saving, for example no connection.
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: AppTextStyles.sectionTitle(
            context,
          )?.copyWith(color: ClubPalette.primary, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: formKey,
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          eyebrow.toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ClubPalette.muted,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(hint, style: AppTextStyles.caption(context)),
                        const SizedBox(height: AppSpacing.lg),
                        ...fields,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (errorMessage != null)
                    FormErrorBanner(message: errorMessage!),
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
      ),
    );
  }
}
