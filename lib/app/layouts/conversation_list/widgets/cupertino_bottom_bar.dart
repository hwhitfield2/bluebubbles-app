import 'dart:ui';

import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/app/layouts/conversation_list/ios_messages_constants.dart';
import 'package:bluebubbles/app/layouts/conversation_list/pages/conversation_list.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/header/header_widgets.dart';
import 'package:bluebubbles/database/models.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CupertinoBottomBar extends StatelessWidget {
  const CupertinoBottomBar({Key? key, required this.controller});

  final ConversationListController controller;

  Widget _buildSearchPill(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final secondaryColor = isLight ? IosMessagesColors.secondaryText : context.theme.colorScheme.outline;
    final iconColor = isLight ? Colors.black87 : context.theme.colorScheme.properOnSurface;

    final pill = Container(
      height: IosMessagesLayout.searchPillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isLight
            ? Colors.white.withValues(alpha: 0.72)
            : context.theme.colorScheme.properSurface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(IosMessagesLayout.searchPillRadius),
        boxShadow: isLight
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
          child: Row(
            children: [
              Icon(CupertinoIcons.search, color: iconColor, size: 24),
              const SizedBox(width: 12),
              Text(
                "Search",
                style: context.theme.textTheme.bodyLarge!.copyWith(
                  color: secondaryColor,
                  fontSize: 18,
                ),
              ),
              const Spacer(),
              if (ss.settings.cameraFAB.value && !kIsWeb && !kIsDesktop)
                GestureDetector(
                  onTap: () => controller.openCamera(context),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(CupertinoIcons.mic_fill, color: iconColor, size: 22),
                  ),
                ),
            ],
          ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => goToSearch(context),
        borderRadius: BorderRadius.circular(IosMessagesLayout.searchPillRadius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(IosMessagesLayout.searchPillRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: pill,
          ),
        ),
      ),
    );
  }

  Widget _buildComposeButton(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final iconColor = isLight ? Colors.black87 : context.theme.colorScheme.properOnSurface;

    final button = Container(
      width: IosMessagesLayout.composeButtonSize,
      height: IosMessagesLayout.composeButtonSize,
      decoration: BoxDecoration(
        color: isLight
            ? Colors.white.withValues(alpha: 0.72)
            : context.theme.colorScheme.properSurface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(IosMessagesLayout.composeButtonRadius),
        boxShadow: isLight
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Icon(CupertinoIcons.pencil, color: iconColor, size: 24),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => controller.openNewChatCreator(context),
        borderRadius: BorderRadius.circular(IosMessagesLayout.composeButtonRadius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(IosMessagesLayout.composeButtonRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: button,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchCompose(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: IosMessagesLayout.bottomBarHorizontalMargin,
        vertical: IosMessagesLayout.bottomBarBottomMargin,
      ),
      child: Row(
        children: [
          Expanded(child: _buildSearchPill(context)),
          const SizedBox(width: 12),
          _buildComposeButton(context),
        ],
      ),
    );
  }

  Widget _buildSelectionActions(BuildContext context) {
    final showArchived = controller.showArchivedChats;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        if (([0, controller.selectedChats.length])
            .contains(controller.selectedChats.where((element) => element.hasUnreadMessage!).length))
          _actionButton(
            context,
            icon: controller.selectedChats[0].hasUnreadMessage!
                ? CupertinoIcons.checkmark_circle
                : CupertinoIcons.checkmark_circle_fill,
            onTap: () {
              for (Chat element in controller.selectedChats) {
                element.toggleHasUnread(!element.hasUnreadMessage!);
              }
              controller.clearSelectedChats();
            },
          ),
        if (([0, controller.selectedChats.length])
            .contains(controller.selectedChats.where((element) => element.muteType == "mute").length))
          _actionButton(
            context,
            icon: controller.selectedChats[0].muteType == "mute"
                ? CupertinoIcons.bell_fill
                : CupertinoIcons.bell_slash_fill,
            onTap: () {
              for (Chat element in controller.selectedChats) {
                element.toggleMute(element.muteType != "mute");
              }
              controller.clearSelectedChats();
            },
          ),
        if (([0, controller.selectedChats.length])
            .contains(controller.selectedChats.where((element) => element.isPinned!).length))
          _actionButton(
            context,
            icon: controller.selectedChats[0].isPinned!
                ? CupertinoIcons.pin_slash
                : CupertinoIcons.pin_fill,
            onTap: () {
              for (Chat element in controller.selectedChats) {
                element.togglePin(!element.isPinned!);
              }
              controller.clearSelectedChats();
            },
          ),
        _actionButton(
          context,
          icon: showArchived ? CupertinoIcons.arrow_up_circle : CupertinoIcons.archivebox_fill,
          onTap: () {
            for (Chat element in controller.selectedChats) {
              element.toggleArchived(!element.isArchived!);
            }
            controller.clearSelectedChats();
          },
        ),
        _actionButton(
          context,
          icon: CupertinoIcons.trash_fill,
          onTap: () {
            for (Chat element in controller.selectedChats) {
              chats.removeChat(element);
              Chat.softDelete(element);
            }
            controller.clearSelectedChats();
          },
        ),
      ],
    );
  }

  Widget _actionButton(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon, color: context.theme.colorScheme.primary, size: 24),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = controller.selectedChats.isNotEmpty;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: hasSelection
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.light
                      ? IosMessagesColors.softButton.withValues(alpha: 0.95)
                      : context.theme.colorScheme.properSurface.withValues(alpha: 0.95),
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                  ),
                ),
                child: _buildSelectionActions(context),
              )
            : _buildSearchCompose(context),
      ),
    );
  }
}
