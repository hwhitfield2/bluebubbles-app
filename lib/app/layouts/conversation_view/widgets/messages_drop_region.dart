import 'package:flutter/material.dart';

/// No-op drop region. Replaces super_drag_and_drop DropRegion to avoid
/// irondash native library on Android (libirondash_engine_context_native.so).
/// Use the attachment button to add files.
class MessagesDropRegion extends StatelessWidget {
  const MessagesDropRegion({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
