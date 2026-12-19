import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

/// A bold, tightly spaced heading with an optional italic serif [accent],
/// for editorial titles such as "Make today a *good* campus day.".
///
/// The parts are read in order as one sentence: [text], then [accent], then
/// [trailing]. Include any spaces between them in the strings.
class EditorialHeading extends StatelessWidget {
  const EditorialHeading(
    this.text, {
    super.key,
    this.accent,
    this.trailing,
    this.style,
    this.accentColor,
    this.textAlign,
    this.maxLines,
  });

  final String text;

  /// Words set in the italic serif.
  final String? accent;

  /// Words after the [accent], in the same style as [text].
  final String? trailing;

  /// Style of the whole heading. Defaults to the theme's headlineMedium.
  final TextStyle? style;

  /// Color of the [accent]. Defaults to the heading's color.
  final Color? accentColor;

  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.headlineMedium;
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (accent != null)
            TextSpan(
              text: accent,
              style: AppTextStyles.serifAccent(
                baseStyle,
              ).copyWith(color: accentColor ?? baseStyle?.color),
            ),
          if (trailing != null) TextSpan(text: trailing),
        ],
      ),
      style: baseStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
