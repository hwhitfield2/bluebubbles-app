import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:get/get.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Search bar for filtering settings. Uses debounced input.
class SettingsSearchBar extends StatelessWidget {
  const SettingsSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    this.debounceMs = 300,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final int debounceMs;

  @override
  Widget build(BuildContext context) {
    final isCupertino = ss.settings.skin.value == Skins.iOS;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: isCupertino
          ? CupertinoSearchTextField(
              controller: controller,
              placeholder: "Search settings",
              onChanged: (value) {
                EasyDebounce.debounce(
                  'settings-search',
                  Duration(milliseconds: debounceMs),
                  () => onChanged(value),
                );
              },
              style: TextStyle(color: context.theme.colorScheme.onSurface),
            )
          : TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: "Search settings",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: context.theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) {
                EasyDebounce.debounce(
                  'settings-search',
                  Duration(milliseconds: debounceMs),
                  () => onChanged(value),
                );
              },
            ),
    );
  }
}
