import 'dart:typed_data';

import 'package:bluebubbles/app/layouts/conversation_details/dialogs/timeframe_picker.dart';
import 'package:bluebubbles/app/layouts/conversation_view/widgets/media_picker/ios_action_panel.dart';
import 'package:bluebubbles/utils/share.dart';
import 'package:bluebubbles/helpers/helpers.dart';
import 'package:bluebubbles/database/models.dart';
import 'package:bluebubbles/services/services.dart';
import 'package:chunked_stream/chunked_stream.dart';
import 'package:file_picker/file_picker.dart' hide PlatformFile;
import 'package:file_picker/file_picker.dart' as pf;
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:giphy_get/giphy_get.dart';
import 'package:hand_signature/signature.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// iMessage-style attachment menu for Android: translucent popup with list layout.
class AndroidAttachmentMenu extends StatelessWidget {
  const AndroidAttachmentMenu({
    super.key,
    required this.controller,
    required this.onDismiss,
  });

  final ConversationViewController controller;
  final VoidCallback onDismiss;

  Future<void> _openCamera(BuildContext context, {String type = 'camera'}) async {
    final granted = (await Permission.camera.request()).isGranted;
    if (!granted) {
      showSnackbar("Error", "Camera access was denied!");
      return;
    }
    late final XFile? file;
    if (type == 'camera') {
      file = await ImagePicker().pickImage(source: ImageSource.camera);
    } else {
      file = await ImagePicker().pickVideo(source: ImageSource.camera);
    }
    if (file != null) {
      controller.pickedAttachments.add(PlatformFile(
        path: file.path,
        name: file.path.split('/').last,
        size: await file.length(),
        bytes: await file.readAsBytes(),
      ));
      onDismiss();
    }
  }

  Future<void> _pickPhotos(BuildContext context) async {
    final files = await ImagePicker().pickMultiImage();
    if (files != null && files.isNotEmpty) {
      for (final file in files) {
        controller.pickedAttachments.add(PlatformFile(
          path: file.path,
          name: file.path.split('/').last,
          size: await file.length(),
          bytes: await file.readAsBytes(),
        ));
      }
      onDismiss();
    }
  }

  Future<void> _pickFiles(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(withReadStream: true, allowMultiple: true);
    if (res == null || res.files.isEmpty) return;
    for (pf.PlatformFile file in res.files) {
      if (file.size / 1024000 > 1000) {
        showSnackbar("Error", "This file is over 1 GB! Please compress it before sending.");
        continue;
      }
      controller.pickedAttachments.add(PlatformFile(
        path: file.path,
        name: file.name,
        bytes: await readByteStream(file.readStream!),
        size: file.size,
      ));
    }
    onDismiss();
  }

  Future<void> _pickGif(BuildContext context) async {
    String giphyKey;
    try {
      giphyKey = dotenv.maybeGet('GIPHY_API_KEY') ?? GIPHY_API_KEY;
    } catch (_) {
      giphyKey = GIPHY_API_KEY;
    }
    if (giphyKey.isEmpty) {
      showSnackbar("GIF", "GIPHY API key not configured. Add GIPHY_API_KEY to .env");
      return;
    }
    final gif = await GiphyGet.getGif(
      context: context,
      apiKey: giphyKey,
      tabColor: context.theme.primaryColor,
      showEmojis: false,
    );
    if (gif?.images?.original != null) {
      try {
        final response = await http.downloadFromUrl(gif!.images!.original!.url);
        if (response.statusCode == 200) {
          final Uint8List? data = response.data as Uint8List?;
          if (data != null) {
            controller.pickedAttachments.add(PlatformFile(
              path: null,
              name: "${gif.title ?? randomString(8)}.gif",
              size: data.length,
              bytes: data,
            ));
            onDismiss();
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _showHandwritten(BuildContext context) async {
    Color selectedColor = context.theme.colorScheme.bubble(context, controller.chat.isIMessage);
    final result = await ColorPicker(
      color: selectedColor,
      onColorChanged: (Color newColor) {
        selectedColor = newColor;
      },
      title: Text("Select Color", style: context.theme.textTheme.titleLarge),
      width: 40,
      height: 40,
      spacing: 0,
      runSpacing: 0,
      borderRadius: 0,
      wheelDiameter: 165,
      enableOpacity: false,
      showColorCode: true,
      colorCodeHasColor: true,
      pickersEnabled: const {ColorPickerType.wheel: true},
      copyPasteBehavior: const ColorPickerCopyPasteBehavior(parseShortHexCode: true),
      actionButtons: const ColorPickerActionButtons(dialogActionButtons: true),
    ).showPickerDialog(
      context,
      barrierDismissible: false,
      constraints: BoxConstraints(
        minHeight: 480,
        minWidth: ns.width(context) - 70,
        maxWidth: ns.width(context) - 70,
      ),
    );
    if (result) {
      final control = HandSignatureControl();
      final drawn = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text("Draw Handwritten Message", style: context.theme.textTheme.titleLarge),
          content: AspectRatio(
            aspectRatio: 1,
            child: Container(
              constraints: const BoxConstraints.expand(),
              child: HandSignature(
                control: control,
                color: selectedColor,
                width: 1.0,
                maxWidth: 10.0,
                type: SignatureDrawType.shape,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text("Cancel", style: context.theme.textTheme.bodyLarge!.copyWith(color: Get.context!.theme.colorScheme.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text("OK", style: context.theme.textTheme.bodyLarge!.copyWith(color: Get.context!.theme.colorScheme.primary)),
            ),
          ],
          backgroundColor: context.theme.colorScheme.properSurface,
        ),
      );
      if (drawn == true) {
        final bytes = await control.toImage(height: 512, fit: false);
        if (bytes != null) {
          final uint8 = bytes.buffer.asUint8List();
          controller.pickedAttachments.add(PlatformFile(
            path: null,
            name: "handwritten-${randomString(3)}.png",
            bytes: uint8,
            size: uint8.lengthInBytes,
          ));
          onDismiss();
        }
      }
    }
  }

  Future<void> _scheduleMessage(BuildContext context) async {
    if (controller.pickedAttachments.isNotEmpty) {
      showSnackbar("Error", "Remove all attachments before scheduling!");
      return;
    }
    if (controller.replyToMessage != null || controller.subjectTextController.text.isNotEmpty) {
      showSnackbar("Error", "Private API features are not supported when scheduling!");
      return;
    }
    final date = await showTimeframePicker("Pick date and time", context, presetsAhead: true);
    if (date != null && date.isAfter(DateTime.now())) {
      controller.scheduledDate.value = date;
      onDismiss();
    }
  }

  static const _cameraColor = Color(0xFF4A90E2);
  static const _photosColor = Color(0xFFFFCC00);
  static const _videoColor = Color(0xFF5AC8FA);
  static const _filesColor = Color(0xFF8E8E93);
  static const _locationColor = Color(0xFF34C759);
  static const _scheduleColor = Color(0xFFFF9500);
  static const _handwrittenColor = Color(0xFFAF52DE);
  static const _imagesColor = Color(0xFFFF3B30);

  @override
  Widget build(BuildContext context) {
    return IOSActionPanel(
      items: [
        ActionRowItem(
          icon: Icons.photo_camera_outlined,
          label: "Camera",
          iconColor: _cameraColor,
          onTap: () => _openCamera(context),
        ),
        ActionRowItem(
          icon: Icons.photo_library_outlined,
          label: "Photos",
          iconColor: _photosColor,
          onTap: () => _pickPhotos(context),
        ),
        ActionRowItem(
          icon: Icons.videocam_outlined,
          label: "Video",
          iconColor: _videoColor,
          onTap: () => _openCamera(context, type: 'video'),
        ),
        ActionRowItem(
          icon: Icons.folder_open_outlined,
          label: "Files",
          iconColor: _filesColor,
          onTap: () => _pickFiles(context),
        ),
        ActionRowItem(
          icon: Icons.location_on_outlined,
          label: "Location",
          iconColor: _locationColor,
          onTap: () async {
            await Share.location(cm.activeChat!.chat);
            onDismiss();
          },
        ),
        ActionRowItem(
          icon: Icons.schedule,
          label: "Schedule",
          iconColor: _scheduleColor,
          onTap: () => _scheduleMessage(context),
        ),
        ActionRowItem(
          icon: Icons.draw,
          label: "Handwritten",
          iconColor: _handwrittenColor,
          onTap: () => _showHandwritten(context),
        ),
        ActionRowItem(
          icon: Icons.gif,
          label: "#images",
          iconColor: _imagesColor,
          onTap: () => _pickGif(context),
        ),
      ],
    );
  }
}
