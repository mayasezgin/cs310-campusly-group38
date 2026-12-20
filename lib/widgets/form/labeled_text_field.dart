import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A text input with a label above it, matching the Campusly form design.
///
/// Used by the club login, sign-up and add event forms so that every field
/// shares the same spacing, label style and validation message style.
class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.minLines,
    this.suffixIcon,
    this.onTap,
    this.autofillHints,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool readOnly;
  final int maxLines;

  /// Lines shown while empty, for a field that grows up to [maxLines].
  final int? minLines;
  final Widget? suffixIcon;
  final VoidCallback? onTap;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return FieldLabel(
      label: label,
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        readOnly: readOnly,
        maxLines: maxLines,
        minLines: minLines,
        onTap: onTap,
        autofillHints: autofillHints,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: campuslyInputDecoration(
          context,
          hintText: hintText,
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}

/// Puts a small bold label above any form [child].
class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.fieldLabel(context)),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

/// Input decoration shared by every Campusly form field and search bar.
///
/// Colors come from the theme, so the field follows the club theme too.
InputDecoration campuslyInputDecoration(
  BuildContext context, {
  String? hintText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final colors = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color, [double width = AppBorders.thin]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hintText,
    prefixIcon: prefixIcon,
    prefixIconColor: colors.primary,
    suffixIcon: suffixIcon,
    suffixIconColor: colors.onSurfaceVariant,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md + 2,
    ),
    border: border(colors.outlineVariant),
    enabledBorder: border(colors.outlineVariant),
    focusedBorder: border(colors.primary, AppBorders.focused),
    errorBorder: border(colors.error),
    focusedErrorBorder: border(colors.error, AppBorders.focused),
    errorMaxLines: 2,
  );
}
