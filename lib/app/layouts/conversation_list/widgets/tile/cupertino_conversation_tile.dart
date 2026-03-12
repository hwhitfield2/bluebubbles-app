import 'dart:async';

import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/app/layouts/conversation_list/dialogs/conversation_peek_view.dart';
import 'package:bluebubbles/app/layouts/conversation_list/ios_messages_constants.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/tile/conversation_tile.dart';
import 'package:bluebubbles/app/wrappers/stateful_boilerplate.dart';
import 'package:bluebubbles/database/database.dart';
import 'package:bluebubbles/database/models.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CupertinoConversationTile extends CustomStateful<ConversationTileController> {
  const CupertinoConversationTile({Key? key, required super.parentController});

  @override
  State<StatefulWidget> createState() => _CupertinoConversationTileState();
}

class _CupertinoConversationTileState extends CustomState<CupertinoConversationTile, void, ConversationTileController> {
  Offset? longPressPosition;

  @override
  void initState() {
    super.initState();
    tag = controller.chat.guid;
    // keep controller in memory since the widget is part of a list
    // (it will be disposed when scrolled out of view)
    forceDelete = false;
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final leading = ChatLeading(
      controller: controller,
      unreadIcon: null,
    );
    final titleStyle = context.theme.textTheme.bodyLarge!.copyWith(
      fontWeight: controller.shouldHighlight.value ? FontWeight.w600 : FontWeight.w600,
      fontSize: 18,
      color: controller.shouldHighlight.value
          ? context.theme.colorScheme.onBubble(context, controller.chat.isIMessage)
          : (isLight ? Colors.black : null),
    );
    final subtitleColor = controller.shouldHighlight.value
        ? context.theme.colorScheme.onBubble(context, controller.chat.isIMessage).withValues(alpha: 0.85)
        : (isLight ? IosMessagesColors.secondaryText : context.theme.colorScheme.outline);
    final child = Material(
      color: Colors.transparent,
      child: MouseRegion(
        onEnter: (event) {
          if ((kIsDesktop || kIsWeb) &&
              controller.listController.isDragSelecting.value &&
              controller.onSelect != null &&
              !controller.isSelected) {
            controller.onSelected();
          }
        },
        child: InkWell(
          mouseCursor: MouseCursor.defer,
          onTap: () => controller.onTap(context),
          onSecondaryTapUp: (details) => controller.onSecondaryTap(Get.context!, details),
          onLongPress: kIsDesktop || kIsWeb
              ? null
              : () async {
                  await peekChat(context, controller.chat, longPressPosition ?? Offset.zero);
                },
          onTapDown: (details) {
            longPressPosition = details.globalPosition;
          },
          child: SizedBox(
            height: IosMessagesLayout.rowHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  UnreadIcon(parentController: controller),
                  leading,
                  const SizedBox(width: IosMessagesLayout.avatarTextGap),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ChatTitle(
                                parentController: controller,
                                style: titleStyle,
                              ),
                            ),
                            CupertinoTrailing(parentController: controller),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: controller.subtitle ??
                              ChatSubtitle(
                                parentController: controller,
                                style: context.theme.textTheme.bodyMedium!.copyWith(
                                  color: subtitleColor,
                                  fontSize: 16,
                                  height: 1.4,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ),
      ),
    ));

    return Obx(() {
      ns.listener.value;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: controller.shouldPartialHighlight.value
              ? context.theme.colorScheme.properSurface.lightenOrDarken(10)
              : controller.shouldHighlight.value
                  ? context.theme.colorScheme.bubble(context, controller.chat.isIMessage)
                  : controller.hoverHighlight.value
                      ? context.theme.colorScheme.properSurface.withOpacity(0.5)
                      : null,
          borderRadius: BorderRadius.circular(
              controller.shouldHighlight.value || controller.shouldPartialHighlight.value || controller.hoverHighlight.value ? 8 : 0),
        ),
        child: ns.isAvatarOnly(context)
            ? InkWell(
                mouseCursor: MouseCursor.defer,
                onTap: () => controller.onTap(context),
                onSecondaryTapUp: (details) => controller.onSecondaryTap(Get.context!, details),
                onLongPress: kIsDesktop || kIsWeb
                    ? null
                    : () async {
                        await peekChat(context, controller.chat, longPressPosition ?? Offset.zero);
                      },
                onTapDown: (details) {
                  longPressPosition = details.globalPosition;
                },
                child: leading,
              )
            : child,
      );
    });
  }
}

class CupertinoTrailing extends CustomStateful<ConversationTileController> {
  const CupertinoTrailing({Key? key, required super.parentController});

  @override
  State<StatefulWidget> createState() => _CupertinoTrailingState();
}

class _CupertinoTrailingState extends CustomState<CupertinoTrailing, void, ConversationTileController> {
  DateTime? dateCreated;
  late final StreamSubscription sub;
  String? cachedLatestMessageGuid = "";
  Message? cachedLatestMessage;

  @override
  void initState() {
    super.initState();
    tag = controller.chat.guid;
    // keep controller in memory since the widget is part of a list
    // (it will be disposed when scrolled out of view)
    forceDelete = false;
    cachedLatestMessage = controller.chat.latestMessage;
    cachedLatestMessageGuid = cachedLatestMessage?.guid;
    dateCreated = cachedLatestMessage?.dateCreated;
    // run query after render has completed
    if (!kIsWeb) {
      updateObx(() {
        final latestMessageQuery = (Database.messages.query(Message_.dateDeleted.isNull())
              ..link(Message_.chat, Chat_.guid.equals(controller.chat.guid))
              ..order(Message_.dateCreated, flags: Order.descending))
            .watch();

        sub = latestMessageQuery.listen((Query<Message> query) async {
          final message = await runAsync(() {
            return query.findFirst();
          });
          if (message != null &&
              ss.settings.statusIndicatorsOnChats.value &&
              (message.dateDelivered != cachedLatestMessage?.dateDelivered || message.dateRead != cachedLatestMessage?.dateRead)) {
            setState(() {});
          }
          cachedLatestMessage = message;
          // check if we really need to update this widget
          if (message != null && message.guid != cachedLatestMessageGuid) {
            if (dateCreated != message.dateCreated) {
              setState(() {
                dateCreated = message.dateCreated;
              });
            }
          }
          cachedLatestMessageGuid = message?.guid;
        });
      });
    } else {
      sub = WebListeners.newMessage.listen((tuple) {
        if (tuple.item2?.guid == controller.chat.guid && (dateCreated == null || tuple.item1.dateCreated!.isAfter(dateCreated!))) {
          cachedLatestMessage = tuple.item1;
          setState(() {
            dateCreated = tuple.item1.dateCreated;
          });
          cachedLatestMessageGuid = tuple.item1.guid;
        }
      });
    }
  }

  @override
  void dispose() {
    sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Obx(() {
            String indicatorText = "";
            if (ss.settings.statusIndicatorsOnChats.value && (cachedLatestMessage?.isFromMe ?? false) && !controller.chat.isGroup) {
              Indicator show = cachedLatestMessage?.indicatorToShow ?? Indicator.NONE;
              if (show != Indicator.NONE) {
                indicatorText = show.name.toLowerCase().capitalizeFirst!;
              }
            }

            final isLight = Theme.of(context).brightness == Brightness.light;
            final timeColor = (cachedLatestMessage?.error ?? 0) > 0
                ? context.theme.colorScheme.error
                : controller.shouldHighlight.value
                    ? context.theme.colorScheme.onBubble(context, controller.chat.isIMessage)
                    : (isLight ? IosMessagesColors.secondaryText : context.theme.colorScheme.outline);

            return Text(
              (cachedLatestMessage?.error ?? 0) > 0
                  ? "Error"
                  : "${indicatorText.isNotEmpty && indicatorText != "None" ? "$indicatorText\n" : ""}${buildDate(dateCreated)}",
              textAlign: TextAlign.right,
              style: context.theme.textTheme.bodySmall!
                  .copyWith(
                    color: timeColor,
                    fontWeight: controller.shouldHighlight.value ? FontWeight.w500 : null,
                    fontSize: 16,
                  )
                  .apply(fontSizeFactor: 1.0),
              overflow: TextOverflow.clip,
            );
          }),
          if (!controller.inSelectMode)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.forward,
                  color: controller.shouldHighlight.value
                      ? context.theme.colorScheme.onBubble(context, controller.chat.isIMessage)
                      : context.theme.colorScheme.outline,
                  size: 15,
                ),
                if (controller.chat.muteType == "mute")
                  Padding(
                      padding: const EdgeInsets.only(top: 5.0),
                      child: Icon(
                        CupertinoIcons.bell_slash_fill,
                        color: controller.shouldHighlight.value
                            ? context.theme.colorScheme.onBubble(context, controller.chat.isIMessage)
                            : context.theme.colorScheme.outline,
                        size: 12,
                      ))
              ],
            ),
        ],
      ),
    );
  }
}

class UnreadIcon extends CustomStateful<ConversationTileController> {
  const UnreadIcon({Key? key, required super.parentController});

  @override
  State<StatefulWidget> createState() => _UnreadIconState();
}

class _UnreadIconState extends CustomState<UnreadIcon, void, ConversationTileController> {

  @override
  void initState() {
    super.initState();
    tag = controller.chat.guid;
    // keep controller in memory since the widget is part of a list
    // (it will be disposed when scrolled out of view)
    forceDelete = false;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final unread = GlobalChatService.unreadState(controller.chat.guid).value;
      return SizedBox(
        width: IosMessagesLayout.unreadGutterWidth,
        child: unread
            ? Center(
                child: Container(
                  width: IosMessagesLayout.unreadDotSize,
                  height: IosMessagesLayout.unreadDotSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(IosMessagesLayout.unreadDotSize / 2),
                    color: Theme.of(context).brightness == Brightness.light
                        ? IosMessagesColors.iosBlue
                        : context.theme.colorScheme.primary,
                  ),
                ),
              )
            : null,
      );
    });
  }
}
