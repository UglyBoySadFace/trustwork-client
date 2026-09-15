import 'package:flutter/material.dart';

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/settings/settings.dart';
import 'package:fluffychat/utils/file_selector.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_modal_action_popup.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// The own-avatar change flow (camera / gallery / remove), moved from
/// `SettingsController.setAvatarAction`. Returns true when the avatar changed.
Future<bool> changeOwnAvatar(
  BuildContext context, {
  required bool hasAvatar,
}) async {
  final actions = [
    if (PlatformInfos.isMobile)
      AdaptiveModalAction(
        value: AvatarAction.camera,
        label: L10n.of(context).openCamera,
        isDefaultAction: true,
        icon: const Icon(Icons.camera_alt_outlined),
      ),
    AdaptiveModalAction(
      value: AvatarAction.file,
      label: L10n.of(context).openGallery,
      icon: const Icon(Icons.photo_outlined),
    ),
    if (hasAvatar)
      AdaptiveModalAction(
        value: AvatarAction.remove,
        label: L10n.of(context).removeYourAvatar,
        isDestructive: true,
        icon: const Icon(Icons.delete_outlined),
      ),
  ];
  final action = actions.length == 1
      ? actions.single.value
      : await showModalActionPopup<AvatarAction>(
          context: context,
          title: L10n.of(context).changeYourAvatar,
          cancelLabel: L10n.of(context).cancel,
          actions: actions,
        );
  if (action == null || !context.mounted) return false;
  final matrix = Matrix.of(context);
  if (action == AvatarAction.remove) {
    final success = await showFutureLoadingDialog(
      context: context,
      future: () => matrix.client.setAvatar(null),
    );
    return success.error == null;
  }
  MatrixFile file;
  if (PlatformInfos.isMobile) {
    final result = await ImagePicker().pickImage(
      source: action == AvatarAction.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 50,
    );
    if (result == null) return false;
    file = MatrixFile(bytes: await result.readAsBytes(), name: result.path);
  } else {
    final result = await selectFiles(context, type: FileType.image);
    final pickedFile = result.firstOrNull;
    if (pickedFile == null) return false;
    file = MatrixFile(
      bytes: await pickedFile.readAsBytes(),
      name: pickedFile.name,
    );
  }
  if (!context.mounted) return false;
  final success = await showFutureLoadingDialog(
    context: context,
    future: () => matrix.client.setAvatar(file),
  );
  return success.error == null;
}
