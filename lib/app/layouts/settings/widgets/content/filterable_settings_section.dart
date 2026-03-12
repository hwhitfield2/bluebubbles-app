import 'package:flutter/material.dart';

/// InheritedWidget that provides the current settings search query.
class SettingsSearchScope extends InheritedWidget {
  const SettingsSearchScope({
    super.key,
    required this.query,
    required super.child,
  });

  final String query;

  static String of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SettingsSearchScope>()?.query ?? '';
  }

  @override
  bool updateShouldNotify(SettingsSearchScope oldWidget) => query != oldWidget.query;
}

/// Wraps a settings section and hides it when the search query doesn't match any of the search terms.
class FilterableSettingsSection extends StatelessWidget {
  const FilterableSettingsSection({
    super.key,
    required this.searchTerms,
    required this.child,
  });

  final List<String> searchTerms;
  final Widget child;

  bool _matches(String query) {
    if (query.trim().isEmpty) return true;
    final lower = query.toLowerCase().trim();
    return searchTerms.any((term) => term.toLowerCase().contains(lower));
  }

  @override
  Widget build(BuildContext context) {
    final query = SettingsSearchScope.of(context);
    if (_matches(query)) {
      return child;
    }
    return const SizedBox.shrink();
  }
}
