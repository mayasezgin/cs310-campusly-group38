import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'campusly_wordmark.dart';

/// Layout of the account screens (login, sign-up, profile completion and
/// email verification): the Campusly wordmark, a title and one short line,
/// then the [children], centered at a comfortable width.
///
/// The page scrolls, so a keyboard, a small screen or large text never hide
/// a field or a button.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// The content is at most this wide on large screens.
  static const maxWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Scaffold(
      backgroundColor: AppColors.background,
      // Only the back button, when there is somewhere to go back to.
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CampuslyWordmark(size: 30),
                  const SizedBox(height: AppSpacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTextStyles.screenTitle(context),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.body(
                        context,
                      )?.copyWith(color: AppColors.muted),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Don't have an account? Sign Up": a line of text with a link button.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onPressed,
  });

  final String question;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          question,
          style: AppTextStyles.body(context)?.copyWith(color: AppColors.muted),
        ),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}
