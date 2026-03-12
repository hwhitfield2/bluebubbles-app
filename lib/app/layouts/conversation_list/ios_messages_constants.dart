import 'package:flutter/material.dart';

/// iOS Messages conversation list pixel spec colors (light mode only).
/// Use with brightness check: apply only when Theme.of(context).brightness == Brightness.light.
class IosMessagesColors {
  IosMessagesColors._();

  static const Color bg = Color(0xFFF5F5F7);
  static const Color softButton = Color(0xFFF0F0F2);
  static const Color secondaryText = Color(0xFF8A8A8E);
  static const Color separator = Color(0xFFE5E5EA);
  static const Color iosBlue = Color(0xFF0A84FF);
  static const Color frosted = Color(0xF2FFFFFF);
}

/// iOS Messages conversation list layout constants.
class IosMessagesLayout {
  IosMessagesLayout._();

  // Header
  static const double headerTopPadding = 14;
  static const double headerHorizontalPadding = 16;
  static const double editButtonWidth = 90;
  static const double editButtonHeight = 48;
  static const double editButtonRadius = 24;
  static const double rightButtonSize = 48;
  static const double rightButtonRadius = 24;

  // Pinned section
  static const double pinnedAvatarSize = 92;
  static const double pinnedLabelGap = 10;
  static const double pinnedRowSpacing = 30;
  static const double pinnedPagePadding = 24;
  static const double pinnedToListGap = 12;
  static const double pinnedScaleFactor = 0.85;

  // Conversation row
  static const double rowHeight = 96;
  static const double rowLeftPadding = 16;
  static const double unreadGutterWidth = 18;
  static const double unreadDotSize = 12;
  static const double avatarSize = 56;
  static const double avatarTextGap = 14;
  static const double separatorLeftInset = 72;
  static const double separatorRightInset = 16;

  // Bottom bar
  static const double bottomBarHorizontalMargin = 16;
  static const double bottomBarBottomMargin = 16;
  static const double searchPillHeight = 56;
  static const double searchPillRadius = 28;
  static const double composeButtonSize = 54;
  static const double composeButtonRadius = 22;
  static const double listBottomPadding = 110;
}
