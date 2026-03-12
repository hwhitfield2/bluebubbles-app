import 'dart:ui';

import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:universal_io/io.dart';

/// iOS 26 Liquid Glass style widget for Android.
/// Wraps child with frosted blur, semi-transparent background, and specular border.
/// Only active when [Platform.isAndroid] and [liquidGlassOnAndroid] setting is true.
class LiquidGlassWidget extends StatelessWidget {
  const LiquidGlassWidget({
    super.key,
    required this.child,
    this.blurSigma = 20,
    this.backgroundOpacity,
    this.borderOpacity,
    this.borderRadius,
    this.borderWidth = 0.5,
    this.border,
    this.decoration,
  });

  final Widget child;
  final double blurSigma;
  final double? backgroundOpacity;
  final double? borderOpacity;
  final BorderRadius? borderRadius;
  final double borderWidth;
  final Border? border;
  final BoxDecoration? decoration;

  /// Whether Liquid Glass effects should be applied.
  /// True when on Android and liquidGlassOnAndroid setting is enabled.
  static bool get isEnabled =>
      !kIsWeb && !kIsDesktop && Platform.isAndroid && ss.settings.liquidGlassOnAndroid.value;

  /// Light mode: 0.08-0.12, Dark mode: 0.12-0.18
  static double _defaultBackgroundOpacity(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? 0.15 : 0.10;
  }

  /// Light: rgba(255,255,255,0.2), Dark: rgba(255,255,255,0.08)
  static double _defaultBorderOpacity(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? 0.08 : 0.2;
  }

  @override
  Widget build(BuildContext context) {
    if (!isEnabled) {
      return child;
    }

    final bgOpacity = backgroundOpacity ?? _defaultBackgroundOpacity(context);
    final borderOp = borderOpacity ?? _defaultBorderOpacity(context);
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withOpacity(borderOp)
        : Colors.white.withOpacity(borderOp);

    final effectiveBorder = border ??
        (borderRadius != null
            ? Border.all(color: borderColor, width: borderWidth)
            : null);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: decoration ??
              BoxDecoration(
                color: surfaceColor.withOpacity(bgOpacity),
                borderRadius: borderRadius,
                border: effectiveBorder,
              ),
          child: child,
        ),
      ),
    );
  }
}
