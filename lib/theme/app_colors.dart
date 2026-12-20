import 'package:flutter/material.dart';

import '../models/event.dart';

/// A soft background color with a readable text and icon color on top.
///
/// Every tone's [foreground] has at least 4.5:1 contrast on its
/// [background], so it is safe for small text.
typedef CategoryTone = ({Color background, Color foreground});

/// The Campusly color palette: the one place where colors are defined.
///
/// Screens should read colors from `Theme.of(context).colorScheme` when they
/// can, and use these constants for brand and category colors the color
/// scheme doesn't have.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Dark green: the main brand color, primary buttons and headings.
  static const primary = Color(0xFF153F34);

  /// Lime: highlights on dark green, such as the hero eyebrow and star.
  static const accent = Color(0xFFD8F48A);

  /// Off-white page background.
  static const background = Color(0xFFF4F5F1);

  /// Orange used only for the period of the "campusly." wordmark and small
  /// decorative marks. It is too light for text (under 3:1 on white).
  static const brandOrange = Color(0xFFED754E);

  // ---------------------------------------------------------------------------
  // Category surfaces
  // ---------------------------------------------------------------------------

  static const transport = Color(0xFFDFEAFC);
  static const dining = Color(0xFFDCEEE0);
  static const academic = Color(0xFFEAE3FB);
  static const social = Color(0xFFFCE4D4);
  static const notices = Color(0xFFFBEFC7);

  /// Lighter tint of [accent], for surfaces that need the lime without its
  /// full strength (the Sports category).
  static const accentSoft = Color(0xFFE6F4B5);

  // Text and icon colors for each category surface.
  static const onTransport = Color(0xFF355DA0);
  static const onDining = Color(0xFF255B43);
  static const onAcademic = Color(0xFF6740A1);
  static const onSocial = Color(0xFFA34C2C);
  static const onNotices = Color(0xFF8A6512);
  static const onAccentSoft = Color(0xFF476B20);

  // ---------------------------------------------------------------------------
  // Neutrals
  // ---------------------------------------------------------------------------

  /// Cards, inputs, search bars and sheets.
  static const surface = Colors.white;

  /// Main text color.
  static const ink = Color(0xFF172E29);

  /// Secondary text, hints and inactive icons. 5:1 on [background].
  static const muted = Color(0xFF5F6B64);

  /// Hairline borders and dividers.
  static const line = Color(0xFFE4E8E2);

  /// Body text on [primary], such as a hero subtitle.
  static const onPrimaryMuted = Color(0xFFD6E6D8);

  // ---------------------------------------------------------------------------
  // Feedback
  // ---------------------------------------------------------------------------

  static const error = Color(0xFFB3261E);
  static const errorSoft = Color(0xFFFCE8E6);
  static const onErrorSoft = Color(0xFFA52D29);

  /// Soft green for something accepted or done. Greener and stronger than
  /// [dining], so it doesn't read as "open".
  static const success = Color(0xFFD5EFCB);
  static const onSuccess = Color(0xFF2B6420);

  /// Light grey for something closed or inactive.
  static const inactive = Color(0xFFEBEDE9);

  // ---------------------------------------------------------------------------
  // Tones
  // ---------------------------------------------------------------------------

  static const transportTone = (background: transport, foreground: onTransport);
  static const diningTone = (background: dining, foreground: onDining);
  static const academicTone = (background: academic, foreground: onAcademic);
  static const socialTone = (background: social, foreground: onSocial);
  static const noticesTone = (background: notices, foreground: onNotices);
  static const accentTone = (background: accentSoft, foreground: onAccentSoft);

  /// White with dark green text, for neutral chips and cards.
  static const neutralTone = (background: surface, foreground: primary);

  static const successTone = (background: success, foreground: onSuccess);

  /// Muted red, for something declined.
  static const errorTone = (background: errorSoft, foreground: onErrorSoft);

  /// Grey with muted text, for something closed.
  static const inactiveTone = (background: inactive, foreground: muted);

  /// Background and text color for each event category.
  ///
  /// The single mapping used by every event card, badge and filter.
  static CategoryTone eventCategory(EventCategory category) =>
      switch (category) {
        EventCategory.academic => academicTone,
        EventCategory.social => socialTone,
        EventCategory.sports => accentTone,
        EventCategory.clubs => transportTone,
      };
}
