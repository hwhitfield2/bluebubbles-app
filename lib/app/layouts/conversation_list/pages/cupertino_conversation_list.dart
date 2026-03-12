import 'dart:math';

import 'package:bluebubbles/app/components/conversation_list_skeleton.dart';
import 'package:bluebubbles/app/components/empty_state_widget.dart';
import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/app/layouts/conversation_list/pages/conversation_list.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/tile/conversation_tile.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/tile/pinned_conversation_tile.dart';
import 'package:bluebubbles/app/layouts/conversation_list/ios_messages_constants.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/cupertino_bottom_bar.dart';
import 'package:bluebubbles/app/layouts/conversation_list/widgets/header/cupertino_header.dart';
import 'package:bluebubbles/app/wrappers/stateful_boilerplate.dart';
import 'package:bluebubbles/app/wrappers/scrollbar_wrapper.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:get/get.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class CupertinoConversationList extends StatefulWidget {
  const CupertinoConversationList({Key? key, required this.parentController});

  final ConversationListController parentController;

  @override
  State<StatefulWidget> createState() => CupertinoConversationListState();
}

class CupertinoConversationListState extends OptimizedState<CupertinoConversationList> {
  bool get showArchived => widget.parentController.showArchivedChats;

  bool get showUnknown => widget.parentController.showUnknownSenders;

  Color get backgroundColor => ss.settings.windowEffect.value == WindowEffect.disabled ? context.theme.colorScheme.background : Colors.transparent;

  ConversationListController get controller => widget.parentController;

  @override
  void initState() {
    super.initState();
    // update widget when background color changes
    if (kIsDesktop) {
      ss.settings.windowEffect.listen((WindowEffect effect) {
        setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: <T>(bool didPop, T? other) {
        if (didPop) return;
        if (controller.inEditMode.value || controller.selectedChats.isNotEmpty) {
          controller.toggleEditMode();
          return;
        }
        if (controller.showArchivedChats || controller.showUnknownSenders) {
          Navigator.of(context).pop();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
      backgroundColor: ss.settings.windowEffect.value != WindowEffect.disabled
          ? Colors.transparent
          : (Theme.of(context).brightness == Brightness.light
              ? IosMessagesColors.bg
              : context.theme.colorScheme.background),
      extendBodyBehindAppBar: !showArchived && !showUnknown,
      appBar: showArchived || showUnknown
          ? AppBar(
              leading: buildBackButton(context),
              elevation: 0,
              systemOverlayStyle: brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              centerTitle: true,
              backgroundColor: Colors.transparent,
              title: Text(showArchived ? "Archive" : "Unknown Senders", style: context.theme.textTheme.titleLarge),
            )
          : null,
      body: Stack(
        children: [
          Listener(
            onPointerUp: (_) => controller.isDragSelecting.value = false,
            child: ScrollbarWrapper(
              showScrollbar: true,
              controller: controller.iosScrollController,
              child: CustomScrollView(
                  controller: controller.iosScrollController,
                  physics: ts.scrollPhysics,
                  slivers: <Widget>[
                    if (!showArchived && !showUnknown) CupertinoHeader(controller: controller),
                    Obx(() {
                      ns.listener.value;
                      controller.inEditMode.value;
                      controller.selectedChats.length;
                      final inEditOrSelected = controller.inEditMode.value || controller.selectedChats.isNotEmpty;
                      final _chats = chats.chats.archivedHelper(showArchived).unknownSendersHelper(showUnknown).bigPinHelper(true);

                      if (_chats.isEmpty) {
                        return const SliverToBoxAdapter(child: SizedBox.shrink());
                      }

                      int rowCount = context.mediaQuery.orientation == Orientation.portrait || kIsDesktop
                          ? ss.settings.pinRowsPortrait.value
                          : ss.settings.pinRowsLandscape.value;
                      int colCount = kIsDesktop ? ss.settings.pinColumnsLandscape.value : ss.settings.pinColumnsPortrait.value;
                      int pinCount = _chats.length;
                      int usedRowCount = min((pinCount / colCount).ceil(), rowCount);
                      int maxOnPage = rowCount * colCount;
                      PageController _controller = PageController();
                      int _pageCount = (pinCount / maxOnPage).ceil();
                      int _filledPageCount = (pinCount / maxOnPage).floor();

                      return SliverPadding(
                        padding: const EdgeInsets.only(bottom: IosMessagesLayout.pinnedToListGap),
                        sliver: SliverToBoxAdapter(
                          child: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
                            double availableWidth = constraints.maxWidth;
                            double spaceBetween = (colCount - 1) * IosMessagesLayout.pinnedRowSpacing;
                            double maxWidth = ((availableWidth - spaceBetween) / colCount).floorToDouble();
                            TextStyle style = context.theme.textTheme.bodyMedium!;
                            double height = usedRowCount * (maxWidth * 1.02 + style.height! * style.fontSize! * 1.4);
                            // avatar only
                            if (ns.isAvatarOnly(context)) {
                              return Center(
                                child: SizedBox(
                                  width: constraints.maxWidth,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: _chats.length,
                                        findChildIndexCallback: (key) => findChildIndexByKey(_chats, key, (item) => item.guid),
                                        itemBuilder: (context, index) {
                                          final chat = _chats[index];
                                          return Center(
                                            heightFactor: 1,
                                            child: ConversationTile(
                                              key: Key(chat.guid),
                                              chat: chat,
                                              controller: controller,
                                              onSelect: inEditOrSelected
                                                  ? (isSelected) {
                                                      if (isSelected) {
                                                        controller.selectedChats.add(chat);
                                                      } else {
                                                        controller.selectedChats.removeWhere((e) => e.guid == chat.guid);
                                                      }
                                                      controller.updateSelectedChats();
                                                    }
                                                  : null,
                                              inSelectMode: controller.inEditMode.value,
                                            ),
                                          );
                                        },
                                      ),
                                      Divider(
                                        color: context.theme.colorScheme.outline.withOpacity(0.5),
                                        thickness: 1,
                                        height: 1,
                                      )
                                    ],
                                  ),
                                ),
                              );
                            }
                            return Center(
                              child: SizedBox(
                                width: constraints.maxWidth,
                                child: Column(
                                  children: <Widget>[
                                    SizedBox(
                                      height: height,
                                      child: PageView.builder(
                                        clipBehavior: Clip.none,
                                        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                        scrollDirection: Axis.horizontal,
                                        controller: _controller,
                                        itemBuilder: (context, index) {
                                          return Wrap(
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            alignment: _pageCount > 1 ? WrapAlignment.start : WrapAlignment.center,
                                            children: List.generate(
                                              index < _filledPageCount ? maxOnPage : _chats.length % maxOnPage,
                                              (_index) {
                                                final chat = _chats[index * maxOnPage + _index];
                                                return PinnedConversationTile(
                                                  key: Key(chat.guid.toString()),
                                                  chat: chat,
                                                  controller: controller,
                                                  onSelect: inEditOrSelected
                                                      ? (isSelected) {
                                                          if (isSelected) {
                                                            controller.selectedChats.add(chat);
                                                          } else {
                                                            controller.selectedChats.removeWhere((e) => e.guid == chat.guid);
                                                          }
                                                          controller.updateSelectedChats();
                                                        }
                                                      : null,
                                                  inSelectMode: controller.inEditMode.value,
                                                );
                                              },
                                            ),
                                          );
                                        },
                                        itemCount: _pageCount,
                                      ),
                                    ),
                                    if (_pageCount > 1)
                                      MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        hitTestBehavior: HitTestBehavior.deferToChild,
                                        child: Padding(
                                          padding: EdgeInsets.zero,
                                          child: SmoothPageIndicator(
                                            count: _pageCount,
                                            controller: _controller,
                                            onDotClicked: kIsDesktop || kIsWeb
                                                ? (page) => _controller.animateToPage(
                                                      page,
                                                      curve: Curves.linear,
                                                      duration: const Duration(milliseconds: 150),
                                                    )
                                                : null,
                                            effect: ColorTransitionEffect(
                                              activeDotColor: context.theme.colorScheme.primary,
                                              dotColor: context.theme.colorScheme.outline,
                                              dotWidth: maxWidth * 0.1,
                                              dotHeight: maxWidth * 0.1,
                                              spacing: maxWidth * 0.07,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                          }),
                        ),
                      );
                    }),
                    Obx(() {
                      controller.inEditMode.value;
                      controller.selectedChats.length;
                      final _chats = chats.chats.archivedHelper(showArchived).unknownSendersHelper(showUnknown).bigPinHelper(false);

                      if (!chats.loadedChatBatch.value) {
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 50),
                            child: ConversationListSkeleton(),
                          ),
                        );
                      }
                      if (_chats.isEmpty) {
                        return SliverToBoxAdapter(
                          child: EmptyStateWidget(
                            title: showArchived
                                ? "You have no archived chats"
                                : showUnknown
                                    ? "You have no messages from unknown senders :)"
                                    : "You have no chats :(",
                            icon: showArchived
                                ? Icons.archive_outlined
                                : showUnknown
                                    ? Icons.person_off_outlined
                                    : Icons.chat_bubble_outline,
                            onActionTap: (showArchived || showUnknown)
                                ? null
                                : () => controller.openNewChatCreator(context),
                            actionLabel: (showArchived || showUnknown)
                                ? null
                                : "Start a new chat",
                            topPadding: 50,
                          ),
                        );
                      }

                      final inEditOrSelected = controller.inEditMode.value || controller.selectedChats.isNotEmpty;
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final chat = chats.chats.firstWhere((e) => e.guid == _chats[index].guid);
                            final child = ConversationTile(
                              key: Key(chat.guid.toString()),
                              chat: chat,
                              controller: controller,
                              onSelect: inEditOrSelected
                                  ? (isSelected) {
                                      if (isSelected) {
                                        controller.selectedChats.add(chat);
                                      } else {
                                        controller.selectedChats.removeWhere((e) => e.guid == chat.guid);
                                      }
                                      controller.updateSelectedChats();
                                    }
                                  : null,
                              inSelectMode: controller.inEditMode.value,
                            );
                            final separator = Obx(() => !ss.settings.hideDividers.value
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      left: IosMessagesLayout.separatorLeftInset,
                                      right: IosMessagesLayout.separatorRightInset,
                                    ),
                                    child: Divider(
                                      color: Theme.of(context).brightness == Brightness.light
                                          ? IosMessagesColors.separator
                                          : context.theme.colorScheme.outline.withOpacity(0.5),
                                      thickness: 0.8,
                                      height: 0.8,
                                    ),
                                  )
                                : const SizedBox.shrink());

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                child,
                                separator,
                              ],
                            );
                          },
                          childCount: _chats.length,
                        ),
                      );
                    }),
                    if (!showArchived && !showUnknown)
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: IosMessagesLayout.listBottomPadding),
                      ),
                  ],
                ),
            ),
          ),
          if (!showArchived && !showUnknown) CupertinoMiniHeader(controller: controller),
          if (!showArchived && !showUnknown) CupertinoBottomBar(controller: controller),
        ],
      ),
    ));
  }
}
