import 'dart:typed_data';

import 'package:bluebubbles/database/models.dart';
import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/material.dart';

/// Displays the conversation background image when the chat has one set.
/// Fetches from the server and displays with BoxFit.cover.
/// On loading or error, shows transparent (caller should have a fallback).
class ConversationBackgroundWidget extends StatefulWidget {
  const ConversationBackgroundWidget({
    super.key,
    required this.chat,
  });

  final Chat chat;

  @override
  State<ConversationBackgroundWidget> createState() => _ConversationBackgroundWidgetState();
}

class _ConversationBackgroundWidgetState extends State<ConversationBackgroundWidget> {
  Uint8List? _imageData;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    if (widget.chat.conversationBackgroundGuid != null) {
      _loadBackground();
    }
  }

  @override
  void didUpdateWidget(covariant ConversationBackgroundWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat.conversationBackgroundGuid != widget.chat.conversationBackgroundGuid) {
      _imageData = null;
      _hasError = false;
      if (widget.chat.conversationBackgroundGuid != null) {
        _loadBackground();
      }
    }
  }

  Future<void> _loadBackground() async {
    if (widget.chat.conversationBackgroundGuid == null) return;
    try {
      final response = await http.getChatBackground(widget.chat.guid);
      if (response.statusCode == 200 && response.data != null) {
        if (mounted) {
          setState(() {
            _imageData = Uint8List.fromList(response.data as List<int>);
            _hasError = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.chat.conversationBackgroundGuid == null || _hasError) {
      return const SizedBox.shrink();
    }
    if (_imageData == null) {
      return const SizedBox.shrink();
    }
    return Image.memory(
      _imageData!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
  }
}
