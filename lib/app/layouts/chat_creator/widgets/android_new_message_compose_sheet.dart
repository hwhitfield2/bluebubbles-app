import 'dart:async';

import 'package:bluebubbles/app/components/avatars/contact_avatar_group_widget.dart';
import 'package:bluebubbles/app/components/avatars/contact_avatar_widget.dart';
import 'package:bluebubbles/app/components/custom_text_editing_controllers.dart';
import 'package:bluebubbles/app/layouts/chat_creator/chat_creator.dart';
import 'package:bluebubbles/app/layouts/chat_creator/widgets/new_message_compose_constants.dart';
import 'package:bluebubbles/app/layouts/chat_creator/widgets/recipient_suggestion_row.dart';
import 'package:bluebubbles/app/layouts/conversation_view/pages/conversation_view.dart';
import 'package:bluebubbles/app/layouts/conversation_view/widgets/text_field/conversation_text_field.dart';
import 'package:bluebubbles/app/wrappers/titlebar_wrapper.dart';
import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/app/layouts/conversation_view/pages/messages_view.dart';
import 'package:bluebubbles/app/wrappers/stateful_boilerplate.dart';
import 'package:bluebubbles/database/database.dart';
import 'package:bluebubbles/database/models.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:bluebubbles/utils/string_utils.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Response;
import 'package:slugify/slugify.dart';
import 'package:tuple/tuple.dart';

/// Android-specific iMessage-style New Message compose sheet (modal).
class AndroidNewMessageComposeSheet extends StatefulWidget {
  const AndroidNewMessageComposeSheet({
    super.key,
    this.initialText = "",
    this.initialAttachments = const [],
    this.initialSelected = const [],
    required this.parentContext,
  });

  final String? initialText;
  final List<PlatformFile> initialAttachments;
  final List<SelectedContact> initialSelected;
  final BuildContext parentContext;

  @override
  State<AndroidNewMessageComposeSheet> createState() => _AndroidNewMessageComposeSheetState();
}

class _AndroidNewMessageComposeSheetState extends OptimizedState<AndroidNewMessageComposeSheet> {
  final TextEditingController addressController = TextEditingController();
  final messageNode = FocusNode();
  late final MentionTextEditingController textController =
      MentionTextEditingController(text: widget.initialText, focusNode: messageNode);
  final SpellCheckTextEditingController subjectController = SpellCheckTextEditingController();
  final FocusNode addressNode = FocusNode();
  final ScrollController addressScrollController = ScrollController();

  List<Contact> contacts = [];
  List<Contact> filteredContacts = [];
  List<Chat> existingChats = [];
  List<Chat> filteredChats = [];
  late final RxList<SelectedContact> selectedContacts = List<SelectedContact>.from(widget.initialSelected).obs;
  final Rxn<ConversationViewController> fakeController = Rxn(null);
  bool iMessage = true;
  bool sms = false;
  String? oldText;
  ConversationViewController? oldController;
  Timer? _debounce;
  Completer<void>? createCompleter;

  bool canCreateGroupChats = ss.canCreateGroupChatSync();

  @override
  void initState() {
    super.initState();

    addressController.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 250), () async {
        final tuple = await SchedulerBinding.instance.scheduleTask(() async {
          if (addressController.text.isEmpty && selectedContacts.isNotEmpty) {
            await findExistingChat();
            return Tuple2(contacts, existingChats);
          }

          if (addressController.text != oldText) {
            oldText = addressController.text;
            if (addressController.text.isNotEmpty && fakeController.value != null) {
              await cm.setAllInactive();
              oldController = fakeController.value;
              fakeController.value = null;
            }
          }
          final query = addressController.text.toLowerCase();
          final _contacts = contacts
              .where((e) =>
                  e.displayName.toLowerCase().contains(query) ||
                  e.phones.firstWhereOrNull((e) => cleansePhoneNumber(e.toLowerCase()).contains(query)) != null ||
                  e.emails.firstWhereOrNull((e) => e.toLowerCase().contains(query)) != null)
              .toList();
          final ids = _contacts.map((e) => e.id);
          final _chats = existingChats.where((e) =>
              ((iMessage && e.isIMessage) || (sms && !e.isIMessage)) &&
              ((e.title?.toLowerCase().contains(query) ?? false) ||
                  e.participants.firstWhereOrNull((e) =>
                          ids.contains(e.contact?.id) ||
                          e.address.contains(query) ||
                          e.displayName.toLowerCase().contains(query)) !=
                      null));
          return Tuple2(_contacts, _chats);
        }, Priority.animation);
        _debounce = null;
        setState(() {
          filteredContacts = List<Contact>.from(tuple.item1);
          filteredChats = List<Chat>.from(tuple.item2);
          if (addressController.text.isNotEmpty) {
            filteredChats.sort((a, b) => a.participants.length.compareTo(b.participants.length));
          }
        });
      });
    });

    updateObx(() {
      if (widget.initialAttachments.isEmpty && !kIsWeb) {
        final query = (Database.contacts.query()..order(Contact_.displayName)).build();
        contacts = query.find().toSet().toList();
        filteredContacts = List<Contact>.from(contacts);
      }
      if (chats.loadedAllChats.isCompleted) {
        existingChats = chats.chats;
        filteredChats = List<Chat>.from(existingChats.where((e) => e.isIMessage));
      } else {
        chats.loadedAllChats.future.then((_) {
          existingChats = chats.chats;
          setState(() {
            filteredChats = List<Chat>.from(existingChats.where((e) => e.isIMessage));
          });
        });
      }
      setState(() {});
      if (widget.initialSelected.isNotEmpty) {
        findExistingChat();
      }
    });
  }

  void addSelected(SelectedContact c) async {
    selectedContacts.add(c);
    try {
      final response = await http.handleiMessageState(c.address);
      c.iMessage.value = response.data["data"]["available"];
    } catch (_) {}
    addressController.text = "";
    findExistingChat();
  }

  void addSelectedList(Iterable<SelectedContact> c) {
    selectedContacts.addAll(c);
    addressController.text = "";
    findExistingChat();
  }

  void removeSelected(SelectedContact c) {
    selectedContacts.remove(c);
    findExistingChat();
  }

  Future<Chat?> findExistingChat({bool checkDeleted = false, bool update = true}) async {
    if (selectedContacts.isEmpty) {
      await cm.setAllInactive();
      fakeController.value = null;
      return null;
    }
    if (selectedContacts.firstWhereOrNull((element) => element.iMessage.value == false) != null) {
      setState(() {
        iMessage = false;
        sms = true;
        filteredChats = List<Chat>.from(existingChats.where((e) => !e.isIMessage));
      });
    } else {
      setState(() {
        iMessage = true;
        sms = false;
        filteredChats = List<Chat>.from(existingChats.where((e) => e.isIMessage));
      });
    }
    Chat? existingChat;
    if (selectedContacts.length == 1) {
      final address = selectedContacts.first.address;
      try {
        existingChat = Chat.findOne(chatIdentifier: slugify(address, delimiter: ''));
      } catch (_) {}
    }
    if (existingChat == null) {
      for (Chat c in (checkDeleted ? Database.chats.getAll() : filteredChats)) {
        if (c.participants.length != selectedContacts.length) continue;
        int matches = 0;
        for (SelectedContact contact in selectedContacts) {
          for (Handle participant in c.participants) {
            if (contact.address.isEmail && !participant.address.isEmail) continue;
            if (contact.address == participant.address) {
              matches += 1;
              break;
            }
            final matchLengths = [15, 14, 13, 12, 11, 10, 9, 8, 7];
            final numeric = contact.address.numericOnly();
            if (matchLengths.contains(numeric.length) &&
                cleansePhoneNumber(participant.address).endsWith(numeric)) {
              matches += 1;
              break;
            }
          }
        }
        if (matches == selectedContacts.length) {
          existingChat = c;
          break;
        }
      }
    }
    if (update) {
      if (existingChat != null) {
        await cm.setActiveChat(existingChat, clearNotifications: false);
        cm.activeChat!.controller = cvc(existingChat);

        if (widget.initialAttachments.isNotEmpty) {
          cm.activeChat!.controller!.pickedAttachments.value = widget.initialAttachments;
        } else if (fakeController.value != null && fakeController.value!.pickedAttachments.isNotEmpty) {
          cm.activeChat!.controller!.pickedAttachments.value = fakeController.value!.pickedAttachments;
        }

        if (widget.initialText != null && widget.initialText!.isNotEmpty) {
          cm.activeChat!.controller!.textController.text = widget.initialText!;
        } else if (fakeController.value?.textController.text != null &&
            fakeController.value!.textController.text.isNotEmpty) {
          cm.activeChat!.controller!.textController.text = fakeController.value!.textController.text;
        } else if (textController.text.isNotEmpty) {
          cm.activeChat!.controller!.textController.text = textController.text;
        }

        fakeController.value = cm.activeChat!.controller;
      } else {
        await cm.setAllInactive();
        fakeController.value = null;
      }
    }
    if (checkDeleted && existingChat?.dateDeleted != null) {
      Chat.unDelete(existingChat!);
      await chats.addChat(existingChat);
    }
    return existingChat;
  }

  void addressOnSubmitted() {
    final text = addressController.text;
    if (text.isEmail || text.isPhoneNumber) {
      addSelected(SelectedContact(displayName: text, address: text));
    } else if (filteredContacts.length == 1) {
      final possibleAddresses = [...filteredContacts.first.phones, ...filteredContacts.first.emails];
      if (possibleAddresses.length == 1) {
        addSelected(SelectedContact(
          displayName: filteredContacts.first.displayName,
          address: possibleAddresses.first,
        ));
      }
    }
  }

  void _navigateToChat(Chat chat, {VoidCallback? onInit}) {
    Navigator.of(context).pop();
    ns.pushAndRemoveUntil(
      widget.parentContext,
      ConversationView(chat: chat, fromChatCreator: true, onInit: onInit),
      (route) => route.isFirst,
      closeActiveChat: false,
      customRoute: PageRouteBuilder(
        pageBuilder: (_, __, ___) => TitleBarWrapper(
          child: ConversationView(chat: chat, fromChatCreator: true, onInit: onInit),
        ),
        transitionDuration: Duration.zero,
      ),
    );
  }

  Future<void> _handleSendMessage({String? effect}) async {
    addressOnSubmitted();
    final chat =
        fakeController.value?.chat ?? await findExistingChat(checkDeleted: true, update: false);
    bool existsOnServer = false;
    if (chat != null) {
      try {
        await http.singleChat(chat.guid);
        existsOnServer = true;
      } catch (_) {}
    }
    if (chat != null && existsOnServer) {
      sendInitialMessage() async {
        if (fakeController.value == null) {
          await cm.setActiveChat(chat, clearNotifications: false);
          cm.activeChat!.controller = cvc(chat);
          cm.activeChat!.controller!.pickedAttachments.value = [];
          fakeController.value = cm.activeChat!.controller;
        } else {
          fakeController.value!.textController.text = textController.text;
          fakeController.value!.pickedAttachments.value = widget.initialAttachments;
          fakeController.value!.subjectTextController.text = subjectController.text;
        }

        await fakeController.value!.send(
          widget.initialAttachments,
          fakeController.value!.textController.text,
          subjectController.text,
          fakeController.value!.replyToMessage?.item1.threadOriginatorGuid ??
              fakeController.value!.replyToMessage?.item1.guid,
          fakeController.value!.replyToMessage?.item2,
          effect,
          false,
        );

        fakeController.value!.replyToMessage = null;
        fakeController.value!.pickedAttachments.clear();
        fakeController.value!.textController.clear();
        fakeController.value!.subjectTextController.clear();
      }

      _navigateToChat(chat, onInit: sendInitialMessage);
      await Future.delayed(const Duration(milliseconds: 500));
    } else {
      if (!(createCompleter?.isCompleted ?? true)) return;
      if (chat != null) {
        chats.removeChat(chat);
        Chat.deleteChat(chat);
      }
      createCompleter = Completer();
      final participants = selectedContacts
          .map((e) => e.address.isEmail ? e.address : cleansePhoneNumber(e.address))
          .toList();
      final method = iMessage ? "iMessage" : "SMS";
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: context.theme.colorScheme.properSurface,
            title: Text(
              "Creating a new $method chat...",
              style: context.theme.textTheme.titleLarge,
            ),
            content: SizedBox(
              height: 70,
              child: Center(
                child: CircularProgressIndicator(
                  backgroundColor: context.theme.colorScheme.properSurface,
                  valueColor: AlwaysStoppedAnimation<Color>(context.theme.colorScheme.primary),
                ),
              ),
            ),
          );
        },
      );
      http.createChat(participants, textController.text, method).then((response) async {
        Chat newChat = Chat.fromMap(response.data["data"]);
        newChat = newChat.save();

        final saved = await cm.fetchChat(newChat.guid);
        if (saved == null) {
          return showSnackbar("Error", "Failed to save chat!");
        }

        newChat = saved;
        bool updated = chats.updateChat(newChat);
        if (!updated) {
          await chats.addChat(newChat);
        }

        final messageRes = await http.chatMessages(newChat.guid, limit: 1);
        if (messageRes.data["data"].length > 0) {
          final messages =
              (messageRes.data["data"] as List<dynamic>).map((e) => Message.fromMap(e)).toList();
          await Chat.bulkSyncMessages(newChat, messages);
        }

        ms(newChat.guid).close(force: true);
        cvc(newChat).close();

        createCompleter?.complete();

        Navigator.of(context).pop();
        _navigateToChat(newChat);
      }).catchError((error) {
        Navigator.of(context).pop();
        showDialog(
          barrierDismissible: false,
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: context.theme.colorScheme.properSurface,
              title: Text(
                "Failed to create chat!",
                style: context.theme.textTheme.titleLarge,
              ),
              content: Text(
                error is Response
                    ? "Reason: (${error.data["error"]["type"]}) -> ${error.data["error"]["message"]}"
                    : error.toString(),
                style: context.theme.textTheme.bodyLarge,
              ),
              actions: [
                TextButton(
                  child: Text("OK",
                      style: context.theme.textTheme.bodyLarge!
                          .copyWith(color: Get.context!.theme.colorScheme.primary)),
                  onPressed: () => Navigator.of(context).pop(),
                )
              ],
            );
          },
        );
        if (!createCompleter!.isCompleted) {
          createCompleter?.completeError(error);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        height: MediaQuery.of(context).size.height,
        color: NewMessageComposeConstants.appBg,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: NewMessageComposeConstants.sheetBg,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(NewMessageComposeConstants.sheetTopRadius),
                  topRight: Radius.circular(NewMessageComposeConstants.sheetTopRadius),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 24,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(NewMessageComposeConstants.sheetTopRadius),
                  topRight: Radius.circular(NewMessageComposeConstants.sheetTopRadius),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(),
                    _buildRecipientField(),
                    _buildIMessageToggle(),
                    Expanded(
                      child: Obx(() {
                        if (fakeController.value != null) {
                          return Container(
                            color: Colors.transparent,
                            child: MessagesView(controller: fakeController.value!),
                          );
                        }
                        if (addressController.text.isEmpty) {
                          return const SizedBox.expand();
                        }
                        return _buildSuggestionsList();
                      }),
                    ),
                    _buildMessageComposerBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.only(top: 38, left: 18, right: 18),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            "New Message",
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: NewMessageComposeConstants.primaryText,
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(NewMessageComposeConstants.closeButtonSize / 2),
                child: Container(
                  width: NewMessageComposeConstants.closeButtonSize,
                  height: NewMessageComposeConstants.closeButtonSize,
                  decoration: BoxDecoration(
                    color: NewMessageComposeConstants.controlBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.xmark,
                    size: 22,
                    color: NewMessageComposeConstants.primaryText,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipientField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NewMessageComposeConstants.horizontalMargin,
        28,
        NewMessageComposeConstants.horizontalMargin,
        0,
      ),
      child: Container(
        height: NewMessageComposeConstants.recipientFieldHeight,
        decoration: BoxDecoration(
          color: NewMessageComposeConstants.controlBg,
          borderRadius: BorderRadius.circular(NewMessageComposeConstants.recipientFieldRadius),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 18),
              child: Text(
                "To: ",
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  color: NewMessageComposeConstants.secondaryText,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                controller: addressScrollController,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeIn,
                      alignment: Alignment.centerLeft,
                      child: Obx(() {
                        if (selectedContacts.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: selectedContacts
                              .map((e) => Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: _buildChip(e),
                                  ))
                              .toList(),
                        );
                      }),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: ns.width(context) - 120),
                      child: Focus(
                        onKeyEvent: (node, event) {
                          if (event is KeyDownEvent) {
                            if (event.logicalKey == LogicalKeyboardKey.backspace &&
                                (addressController.selection.start == 0 ||
                                    addressController.text.isEmpty)) {
                              if (selectedContacts.isNotEmpty) {
                                removeSelected(selectedContacts.last);
                              }
                              return KeyEventResult.handled;
                            } else if (!HardwareKeyboard.instance.isShiftPressed &&
                                event.logicalKey == LogicalKeyboardKey.tab) {
                              messageNode.requestFocus();
                              return KeyEventResult.handled;
                            }
                          }
                          return KeyEventResult.ignored;
                        },
                        child: TextField(
                          textCapitalization: TextCapitalization.sentences,
                          focusNode: addressNode,
                          autocorrect: false,
                          controller: addressController,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                            color: NewMessageComposeConstants.primaryText,
                          ),
                          maxLines: 1,
                          selectionControls: cupertinoTextSelectionControls,
                          enableIMEPersonalizedLearning: !ss.settings.incognitoKeyboard.value,
                          textInputAction: TextInputAction.done,
                          cursorColor: NewMessageComposeConstants.caretBlue,
                          cursorHeight: 28,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            fillColor: Colors.transparent,
                            contentPadding: EdgeInsets.symmetric(vertical: 16),
                            isDense: true,
                            isCollapsed: true,
                          ),
                          onSubmitted: (_) => addressOnSubmitted(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    // TODO: Open contact picker
                  },
                  borderRadius: BorderRadius.circular(NewMessageComposeConstants.recipientPlusSize / 2),
                  child: Container(
                    width: NewMessageComposeConstants.recipientPlusSize,
                    height: NewMessageComposeConstants.recipientPlusSize,
                    decoration: BoxDecoration(
                      color: NewMessageComposeConstants.controlBg2,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.plus,
                      size: 22,
                      color: NewMessageComposeConstants.primaryText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(SelectedContact e) {
    return Obx(() {
      final color = e.iMessage.value == true
          ? NewMessageComposeConstants.iosBlue.withOpacity(0.2)
          : e.iMessage.value == false
              ? NewMessageComposeConstants.iosGreen.withOpacity(0.2)
              : NewMessageComposeConstants.controlBg2;
      final textColor = e.iMessage.value == true
          ? NewMessageComposeConstants.iosBlue
          : e.iMessage.value == false
              ? NewMessageComposeConstants.iosGreen
              : NewMessageComposeConstants.primaryText;
      return Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => removeSelected(e),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e.displayName, style: TextStyle(fontSize: 15, color: textColor)),
                const SizedBox(width: 4),
                const Icon(CupertinoIcons.xmark, size: 14, color: NewMessageComposeConstants.primaryText),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildIMessageToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NewMessageComposeConstants.horizontalMargin,
        16,
        NewMessageComposeConstants.horizontalMargin,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: iMessage ? NewMessageComposeConstants.iosBlue.withOpacity(0.2) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () async {
                  selectedContacts.clear();
                  addressController.text = "";
                  setState(() {
                    iMessage = true;
                    sms = false;
                    filteredChats = List<Chat>.from(existingChats.where((e) => e.isIMessage));
                  });
                  await cm.setAllInactive();
                  fakeController.value = null;
                },
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("iMessage", style: TextStyle(fontSize: 15)),
                      SizedBox(width: 6),
                      Icon(CupertinoIcons.chat_bubble, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              color: sms ? NewMessageComposeConstants.iosGreen.withOpacity(0.2) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () async {
                  selectedContacts.clear();
                  addressController.text = "";
                  setState(() {
                    iMessage = false;
                    sms = true;
                    filteredChats = List<Chat>.from(existingChats.where((e) => !e.isIMessage));
                  });
                  await cm.setAllInactive();
                  fakeController.value = null;
                },
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("SMS", style: TextStyle(fontSize: 15)),
                      SizedBox(width: 6),
                      Icon(Icons.sms_outlined, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsList() {
    final query = addressController.text.toLowerCase();
    final items = <_SuggestionItem>[];

    for (final chat in filteredChats) {
      final hideInfo = ss.settings.redactedMode.value && ss.settings.hideContactInfo.value;
      final title = hideInfo ? (chat.participants.length > 1 ? "Group Chat" : chat.participants[0].fakeName) : chat.properTitle;
      final subtitle = hideInfo ? "" : (!chat.isGroup && chat.participants.isNotEmpty
          ? (chat.participants.first.formattedAddress ?? chat.participants.first.address)
          : chat.getChatCreatorSubtitle());
      items.add(_SuggestionItem(
        title: title,
        subtitle: subtitle,
        avatar: ContactAvatarGroupWidget(chat: chat, editable: false, size: NewMessageComposeConstants.suggestionAvatarSize),
        isPrimaryMatch: true,
        onTap: () => addSelectedList(chat.participants
            .where((e) => selectedContacts.firstWhereOrNull((c) => c.address == e.address) == null)
            .map((e) => SelectedContact(displayName: e.displayName, address: e.address, isIMessage: chat.isIMessage))),
        showChevron: chat.participants.length > 1,
      ));
    }

    for (final contact in filteredContacts) {
      contact.phones = getUniqueNumbers(contact.phones);
      contact.emails = getUniqueEmails(contact.emails);
      final hideInfo = ss.settings.redactedMode.value && ss.settings.hideContactInfo.value;

      for (final phone in contact.phones) {
        if (selectedContacts.firstWhereOrNull((c) => c.address == phone) != null) continue;
        items.add(_SuggestionItem(
          title: hideInfo ? "Contact" : contact.displayName,
          subtitle: hideInfo ? "" : phone,
          avatar: ContactAvatarWidget(
            handle: Handle(address: phone),
            contact: contact,
            editable: false,
            size: NewMessageComposeConstants.suggestionAvatarSize,
            scaleSize: false,
          ),
          isPrimaryMatch: contact.displayName.toLowerCase().contains(query) ||
              phone.toLowerCase().contains(query),
          onTap: () => addSelected(SelectedContact(displayName: contact.displayName, address: phone)),
          showChevron: contact.phones.length + contact.emails.length > 1,
        ));
      }
      for (final email in contact.emails) {
        if (selectedContacts.firstWhereOrNull((c) => c.address == email) != null) continue;
        items.add(_SuggestionItem(
          title: hideInfo ? "Contact" : contact.displayName,
          subtitle: hideInfo ? "" : email,
          avatar: ContactAvatarWidget(
            handle: Handle(address: email),
            contact: contact,
            editable: false,
            size: NewMessageComposeConstants.suggestionAvatarSize,
            scaleSize: false,
          ),
          isPrimaryMatch: contact.displayName.toLowerCase().contains(query) ||
              email.toLowerCase().contains(query),
          onTap: () => addSelected(SelectedContact(displayName: contact.displayName, address: email)),
          showChevron: contact.phones.length + contact.emails.length > 1,
        ));
      }
    }

    if (items.isEmpty && chats.loadedAllChats.isCompleted) {
      return Center(
        child: Text(
          "No contacts found",
          style: TextStyle(
            fontSize: 16,
            color: NewMessageComposeConstants.secondaryText,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        thickness: 1,
        color: NewMessageComposeConstants.separator,
        indent: NewMessageComposeConstants.horizontalMargin +
            NewMessageComposeConstants.suggestionAvatarSize +
            14,
        endIndent: NewMessageComposeConstants.horizontalMargin,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return RecipientSuggestionRow(
          title: item.title,
          subtitle: item.subtitle,
          avatar: item.avatar,
          query: query,
          isPrimaryMatch: item.isPrimaryMatch,
          showChevron: item.showChevron,
          onTap: item.onTap,
        );
      },
    );
  }

  Widget _buildMessageComposerBar() {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(
        left: NewMessageComposeConstants.horizontalMargin,
        right: NewMessageComposeConstants.horizontalMargin,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 12,
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                // TODO: Open attachment picker
              },
              borderRadius: BorderRadius.circular(NewMessageComposeConstants.bottomBarButtonSize / 2),
              child: Container(
                width: NewMessageComposeConstants.bottomBarButtonSize,
                height: NewMessageComposeConstants.bottomBarButtonSize,
                decoration: BoxDecoration(
                  color: NewMessageComposeConstants.controlBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.plus,
                  size: 24,
                  color: NewMessageComposeConstants.primaryText,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Theme(
              data: context.theme.copyWith(
                primaryColor: context.theme.colorScheme.bubble(context, iMessage),
                colorScheme: context.theme.colorScheme.copyWith(
                  primary: context.theme.colorScheme.bubble(context, iMessage),
                  onPrimary: context.theme.colorScheme.onBubble(context, iMessage),
                ),
              ),
              child: Focus(
                onKeyEvent: (node, event) {
                  if (event is KeyDownEvent &&
                      HardwareKeyboard.instance.isShiftPressed &&
                      event.logicalKey == LogicalKeyboardKey.tab) {
                    addressNode.requestFocus();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: TextFieldComponent(
                  focusNode: messageNode,
                  subjectTextController: subjectController,
                  textController: textController,
                  controller: fakeController.value,
                  recorderController: null,
                  initialAttachments: widget.initialAttachments,
                  sendMessage: _handleSendMessage,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionItem {
  final String title;
  final String subtitle;
  final Widget avatar;
  final bool isPrimaryMatch;
  final VoidCallback onTap;
  final bool showChevron;

  _SuggestionItem({
    required this.title,
    required this.subtitle,
    required this.avatar,
    required this.isPrimaryMatch,
    required this.onTap,
    this.showChevron = false,
  });
}
