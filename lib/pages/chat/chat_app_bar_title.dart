import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/sync_status_localization.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';

/// Chat header title: the compact `Avatar_Name_combo` with the
/// [ChatContactStatus] line ("(Verified)" / orange "(unknown)", gate L6).
/// While the client is syncing or offline, the sync status takes over the
/// second line.
class ChatAppBarTitle extends StatelessWidget {
  final ChatController controller;
  const ChatAppBarTitle(this.controller, {super.key});

  /// Sync-status spinner, sized to the 8px status line.
  static const double syncSpinnerSize = 10;

  @override
  Widget build(BuildContext context) {
    final room = controller.room;
    if (controller.selectedEvents.isNotEmpty) {
      return Text(
        controller.selectedEvents.length.toString(),
        style: TextStyle(
          color: Theme.of(context).colorScheme.onTertiaryContainer,
        ),
      );
    }
    final cache = Matrix.of(context).contactsCache;
    final roomName = contactRequestRoomTitle(room, cache, L10n.of(context));
    final contactStatus = chatContactStatus(room, cache);
    final unknown = contactStatus == ChatContactStatus.unknown;
    return InkWell(
      hoverColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      // Accepted contacts open their contact page; groups, pending requests
      // and other DMs keep chat details.
      onTap: controller.isArchived
          ? null
          : contactStatus == ChatContactStatus.verified
          ? () => context.go('/rooms/${room.id}/contact')
          : () => FluffyThemes.isThreeColumnMode(context)
                ? controller.toggleDisplayChatDetailsColumn()
                : context.go('/rooms/${room.id}/details'),
      child: Row(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: room.client.onSyncStatus.stream,
              builder: (context, snapshot) {
                final status =
                    room.client.onSyncStatus.value ??
                    const SyncStatusUpdate(SyncStatus.waitingForResponse);
                final synced =
                    FluffyThemes.isColumnMode(context) ||
                    (room.client.onSync.value != null &&
                        status.status != SyncStatus.error &&
                        room.client.prevBatch != null);
                return AvatarNameCombo(
                  layout: AvatarNameComboLayout.compact,
                  unknown: unknown,
                  verified: contactStatus == ChatContactStatus.verified,
                  avatar: Hero(
                    tag: 'content_banner',
                    child: Avatar(
                      mxContent: room.avatar,
                      name: roomName,
                      size: AvatarNameCombo.compactAvatarSize,
                      identity: unknown
                          ? AvatarIdentity.unknown
                          : AvatarIdentity.known,
                      unknownStyle: AvatarUnknownStyle.ringed,
                    ),
                  ),
                  name: roomName,
                  subtitle: synced
                      ? null
                      : Row(
                          children: [
                            SizedBox.square(
                              dimension: syncSpinnerSize,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 1,
                                value: status.progress,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(status.calcLocalizedString(context)),
                            ),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
