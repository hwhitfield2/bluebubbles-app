import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A reusable empty state widget with optional illustration, text, loading indicator, and CTA.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.isLoading = false,
    this.onActionTap,
    this.actionLabel,
    this.topPadding = 50,
    this.progressIndicatorSize = 15,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool isLoading;
  final VoidCallback? onActionTap;
  final String? actionLabel;
  final double topPadding;
  final double progressIndicatorSize;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.only(top: topPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Icon(
                  icon,
                  size: 64,
                  color: context.theme.colorScheme.outline.withOpacity(0.5),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                title,
                style: context.theme.textTheme.titleMedium?.copyWith(
                  color: context.theme.colorScheme.onSurface,
                ) ?? context.textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  subtitle!,
                  style: context.theme.textTheme.bodyMedium?.copyWith(
                    color: context.theme.colorScheme.outline,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (isLoading) ...[
              const SizedBox(height: 16),
              buildProgressIndicator(context, size: progressIndicatorSize),
            ],
            if (!isLoading && onActionTap != null && actionLabel != null) ...[
              const SizedBox(height: 24),
              _buildActionButton(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    final isCupertino = ss.settings.skin.value == Skins.iOS;
    if (isCupertino) {
      return CupertinoButton(
        onPressed: onActionTap,
        child: Text(actionLabel!),
      );
    }
    return FilledButton(
      onPressed: onActionTap,
      child: Text(actionLabel!),
    );
  }
}
