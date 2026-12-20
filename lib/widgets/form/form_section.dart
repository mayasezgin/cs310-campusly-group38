import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A titled group of form fields, such as "Date and place".
///
/// The title is a small uppercase heading, so the groups stand apart while
/// the field labels stay the main text. Groups after the [first] get a
/// little more space above them.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.title,
    required this.children,
    this.first = false,
  });

  /// Written in sentence case; shown in uppercase.
  final String title;
  final List<Widget> children;

  /// Whether this is the form's first group, with no extra space above.
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Read in normal case, as some screen readers spell out capitals.
          Semantics(
            header: true,
            label: title,
            child: ExcludeSemantics(
              child: Text(
                title.toUpperCase(),
                style: AppTextStyles.eyebrow(
                  context,
                )?.copyWith(color: AppColors.muted),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}
