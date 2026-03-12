import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/material.dart';

class SettingsHeader extends StatelessWidget {
  final TextStyle? iosSubtitle;
  final TextStyle? materialSubtitle;
  final String text;
  final IconData? icon;

  SettingsHeader({
    required this.iosSubtitle,
    required this.materialSubtitle,
    required this.text,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (ss.settings.skin.value == Skins.Samsung) return const SizedBox(height: 15);
    final iconData = icon ?? _defaultIconForHeader(text);
    return Container(
      height: ss.settings.skin.value == Skins.iOS ? 60 : 44,
      alignment: Alignment.bottomLeft,
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.only(bottom: 8.0, left: ss.settings.skin.value == Skins.iOS ? 30 : 15),
        child: Row(
          children: [
            if (iconData != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  iconData,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                ),
              ),
            Text(text.psCapitalize, style: ss.settings.skin.value == Skins.iOS ? iosSubtitle : materialSubtitle),
          ],
        ),
      ),
    );
  }

  IconData? _defaultIconForHeader(String text) {
    final lower = text.toLowerCase();
    if (lower.contains("server") || lower.contains("connection")) return Icons.router;
    if (lower.contains("notification")) return Icons.notifications_outlined;
    if (lower.contains("theme") || lower.contains("appearance")) return Icons.palette_outlined;
    if (lower.contains("chat") || lower.contains("conversation")) return Icons.chat_bubble_outline;
    if (lower.contains("message")) return Icons.message_outlined;
    if (lower.contains("profile")) return Icons.person_outline;
    if (lower.contains("about")) return Icons.info_outline;
    if (lower.contains("advanced")) return Icons.settings;
    return null;
  }
}
