import 'package:bluebubbles/app/layouts/chat_creator/widgets/new_message_compose_constants.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Builds TextSpans with match highlighting: matched substrings are bold.
List<TextSpan> buildMatchHighlightSpans({
  required String text,
  required String query,
  required TextStyle normalStyle,
  required TextStyle boldStyle,
}) {
  if (query.isEmpty) {
    return [TextSpan(text: text, style: normalStyle)];
  }

  final lowerText = text.toLowerCase();
  final lowerQuery = query.toLowerCase();
  final spans = <TextSpan>[];
  int start = 0;

  while (start < text.length) {
    final matchIndex = lowerText.indexOf(lowerQuery, start);
    if (matchIndex == -1) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
      break;
    }
    if (matchIndex > start) {
      spans.add(TextSpan(text: text.substring(start, matchIndex), style: normalStyle));
    }
    spans.add(TextSpan(
      text: text.substring(matchIndex, matchIndex + query.length),
      style: boldStyle,
    ));
    start = matchIndex + query.length;
  }

  return spans;
}

/// A single row in the recipient suggestions list, matching the iMessage spec.
class RecipientSuggestionRow extends StatelessWidget {
  const RecipientSuggestionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.avatar,
    required this.query,
    required this.onTap,
    this.isPrimaryMatch = false,
    this.isBusiness = false,
    this.showChevron = false,
    this.formattedSubtitle,
  });

  final String title;
  final String subtitle;
  final Widget avatar;
  final String query;
  final VoidCallback onTap;
  final bool isPrimaryMatch;
  final bool isBusiness;
  final bool showChevron;
  final String? formattedSubtitle;

  @override
  Widget build(BuildContext context) {
    final hideInfo = ss.settings.redactedMode.value && ss.settings.hideContactInfo.value;
    final displayTitle = hideInfo ? "Contact" : title;
    final displaySubtitle = hideInfo ? "" : (formattedSubtitle ?? subtitle);

    Color nameColor;
    if (isBusiness) {
      nameColor = NewMessageComposeConstants.iosGreen;
    } else if (isPrimaryMatch) {
      nameColor = NewMessageComposeConstants.iosBlue;
    } else {
      nameColor = NewMessageComposeConstants.secondaryText;
    }

    final normalStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w400,
      color: nameColor,
    );
    final boldStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: nameColor,
    );

    final nameSpans = buildMatchHighlightSpans(
      text: displayTitle,
      query: query,
      normalStyle: normalStyle,
      boldStyle: boldStyle,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: NewMessageComposeConstants.horizontalMargin,
            vertical: 12,
          ),
          child: Row(
            children: [
              SizedBox(
                width: NewMessageComposeConstants.suggestionAvatarSize,
                height: NewMessageComposeConstants.suggestionAvatarSize,
                child: avatar,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(children: nameSpans),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    if (displaySubtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        displaySubtitle,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: nameColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ],
                ),
              ),
              if (showChevron)
                Container(
                  width: NewMessageComposeConstants.trailingChevronSize,
                  height: NewMessageComposeConstants.trailingChevronSize,
                  decoration: BoxDecoration(
                    color: NewMessageComposeConstants.trailingChevronBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: NewMessageComposeConstants.primaryText,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
