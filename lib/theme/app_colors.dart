import 'package:flutter/material.dart';

/// SunFound design palette, matching the team's Figma design
/// ("Mobile Application – Final Flow"): bright blue primary on a white
/// canvas, lavender image surfaces and soft dot-status pills.
abstract final class AppColors {
  static const Color primary = Color(0xFF0D6EF5);
  static const Color primaryDark = Color(0xFF0B5ED7);

  /// Lavender-blue surface used behind item photos and placeholders.
  static const Color imageSurface = Color(0xFFE3EBFA);

  /// Very light blue-grey background of cards and list sections.
  static const Color cardSoft = Color(0xFFF4F6FB);

  /// Pale blue hero background on the item detail screen.
  static const Color heroSurface = Color(0xFFEAF0FC);

  // Status pills (dot + text on a soft tint with a matching border).
  static const Color lostText = Color(0xFFE5484D);
  static const Color lostSoft = Color(0xFFFDECEC);
  static const Color foundText = Color(0xFF188A42);
  static const Color foundSoft = Color(0xFFE3F7E9);

  /// Success circle green (verification / submitted screens).
  static const Color success = Color(0xFF21A94D);

  /// Destructive actions: soft red fill with red border and text.
  static const Color danger = Color(0xFFE5484D);
  static const Color dangerSoft = Color(0xFFFDECEC);

  // "Availability" chips on My Reports rows.
  static const Color pendingSoft = Color(0xFFFBEBD7);
  static const Color pendingText = Color(0xFFC77E1F);
  static const Color availableSoft = Color(0xFFDBEDF7);
  static const Color availableText = Color(0xFF20698A);
  static const Color claimedFill = Color(0xFFC9CDD3);
  static const Color claimedText = Color(0xFF3F454D);

  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6F7789);

  /// Hairline border of outlined inputs and unselected option cards.
  static const Color border = Color(0xFFE0E4EA);
}
