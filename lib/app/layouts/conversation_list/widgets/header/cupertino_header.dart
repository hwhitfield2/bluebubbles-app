import 'dart:ui';

import 'package:bluebubbles/app/components/liquid_glass_widget.dart';
import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/app/layouts/conversation_list/ios_messages_constants.dart';
import 'package:bluebubbles/app/layouts/conversation_list/pages/conversation_list.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/header/header_widgets.dart';
import 'package:bluebubbles/app/wrappers/fade_on_scroll.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CupertinoHeader extends StatelessWidget {
  const CupertinoHeader({Key? key, required this.controller});

  final ConversationListController controller;

  @override
  Widget build(BuildContext context) {
    final double topMargin = context.orientation == Orientation.landscape && context.isPhone
        ? 20
        : kIsDesktop || kIsWeb
            ? 40
            : kToolbarHeight + 30;

    return SliverToBoxAdapter(
      child: FadeOnScroll(
        scrollController: controller.iosScrollController,
        zeroOpacityOffset: topMargin + 15,
        child: Container(
          margin: EdgeInsets.only(
            top: topMargin,
            left: IosMessagesLayout.headerHorizontalPadding,
            right: IosMessagesLayout.headerHorizontalPadding,
            bottom: 5,
          ),
          child: Obx(() {
            ns.listener.value;
            controller.inEditMode.value;
            final inEditOrSelected = controller.inEditMode.value || controller.selectedChats.isNotEmpty;

            if (ns.isAvatarOnly(context)) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: OverflowMenu(extraItems: true, controller: controller),
                  ),
                ],
              );
            }

            return Row(
              children: [
                // Left: Edit / Done button (oval, soft gray per spec)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: controller.toggleEditMode,
                    borderRadius: BorderRadius.circular(IosMessagesLayout.editButtonRadius),
                    child: LiquidGlassWidget(
                      borderRadius: BorderRadius.circular(IosMessagesLayout.editButtonRadius),
                      child: Container(
                        width: IosMessagesLayout.editButtonWidth,
                        height: IosMessagesLayout.editButtonHeight,
                        alignment: Alignment.center,
                        decoration: LiquidGlassWidget.isEnabled
                            ? null
                            : BoxDecoration(
                                color: Theme.of(context).brightness == Brightness.light
                                    ? IosMessagesColors.softButton
                                    : context.theme.colorScheme.properSurface,
                                borderRadius: BorderRadius.circular(IosMessagesLayout.editButtonRadius),
                              ),
                        child: Text(
                          inEditOrSelected ? "Done" : "Edit",
                          style: context.textTheme.bodyMedium!.copyWith(
                            color: context.theme.colorScheme.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Center: Messages (dead center)
                Expanded(
                  child: Center(
                    child: HeaderText(
                      controller: controller,
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Right: Overflow menu only (48x48 circular, soft button)
                OverflowMenu(
                  extraItems: true,
                  controller: controller,
                  buttonSize: IosMessagesLayout.rightButtonSize,
                  buttonBackgroundColor: Theme.of(context).brightness == Brightness.light
                      ? IosMessagesColors.softButton
                      : null,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class CupertinoMiniHeader extends StatelessWidget {
  const CupertinoMiniHeader({Key? key, required this.controller});

  final ConversationListController controller;

  @override
  Widget build(BuildContext context) {
    final double topMargin = context.orientation == Orientation.landscape && context.isPhone
        ? 20
        : kIsDesktop || kIsWeb
            ? 60
            : kToolbarHeight + 30;

    return IgnorePointer(
      child: FadeOnScroll(
        scrollController: controller.iosScrollController,
        fullOpacityOffset: topMargin + 15,
        child: LiquidGlassWidget.isEnabled
            ? LiquidGlassWidget(
                blurSigma: 20,
                child: Obx(() {
                  ns.listener.value;
                  return SizedBox(
                    width: ns.width(context),
                    height: (topMargin - 20).clamp(kIsDesktop ? 65 : 40, double.infinity),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: kIsDesktop ? 10 : 5),
                        child: Text(
                          controller.showArchivedChats
                              ? "Archive"
                              : controller.showUnknownSenders
                                  ? "Unknown Senders"
                                  : "Messages",
                          style: context.theme.textTheme.titleMedium!.copyWith(
                              color: context.theme.colorScheme.properOnSurface),
                        ),
                      ),
                    ),
                  );
                }),
              )
            : ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Obx(() {
              ns.listener.value;
              return Container(
                width: ns.width(context),
                height: (topMargin - 20).clamp(kIsDesktop ? 65 : 40, double.infinity),
                color: context.theme.colorScheme.properSurface.withOpacity(0.5),
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: kIsDesktop ? 10 : 5),
                  child: Text(
                    controller.showArchivedChats
                        ? "Archive"
                        : controller.showUnknownSenders
                        ? "Unknown Senders"
                        : "Messages",
                    style: context.textTheme.titleMedium!.copyWith(color: context.theme.colorScheme.properOnSurface),
                  ),
                ),
              );
            })
          ),
        ),
      ),
    );
  }
}
