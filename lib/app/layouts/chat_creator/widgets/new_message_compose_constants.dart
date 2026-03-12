import 'package:flutter/material.dart';

/// iMessage-style color palette and measurements for the New Message compose sheet.
class NewMessageComposeConstants {
  NewMessageComposeConstants._();

  // Colors
  static const Color sheetBg = Color(0xFFF7F7F8);
  static const Color appBg = Color(0xFFEFEFF1);
  static const Color controlBg = Color(0xFFF1F1F2);
  static const Color controlBg2 = Color(0xFFEAEAEA);
  static const Color primaryText = Color(0xFF000000);
  static const Color secondaryText = Color(0xFF7C7C80);
  static const Color iosBlue = Color(0xFF0A84FF);
  static const Color iosGreen = Color(0xFF34C759);
  static const Color separator = Color(0xFFD9D9DD);
  static const Color caretBlue = Color(0xFF2F6BFF);
  static const Color trailingChevronBg = Color(0xFFE8E8E9);

  // Measurements
  static const double sheetTopRadius = 36;
  static const double horizontalMargin = 18;
  static const double topHeaderHeight = 110;
  static const double closeButtonSize = 56;
  static const double recipientFieldHeight = 56;
  static const double recipientFieldRadius = 28;
  static const double recipientPlusSize = 42;
  static const double suggestionRowHeight = 86;
  static const double suggestionAvatarSize = 42;
  static const double trailingChevronSize = 33;
  static const double bottomBarButtonSize = 56;
  static const double messageFieldHeight = 56;
  static const double messageFieldRadius = 28;
}
