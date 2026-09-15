import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/sync_status_localization.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/presence_builder.dart';
import 'package:fluffychat/widgets/trustwork/avatar_name_combo.dart';

class ChatAppBarTitle extends StatelessWidget {
  final ChatController controller;
  const ChatAppBarTitle(this.controller, {super.key});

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
    final dmId = room.directChatMatrixID;
    // Outgoing pending requests keep their neutral "Pending request" title.
    final unknown =
        dmId != null && !cache.isContact(dmId) && roomName != 'Pending request';
    return InkWell(
      hoverColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: controller.isArchived
          ? null
          : () => FluffyThemes.isThreeColumnMode(context)
                ? controller.toggleDisplayChatDetailsColumn()
                : context.go('/rooms/${room.id}/details'),
      child: Row(
        children: [
          Expanded(
            child: AvatarNameCombo(
              gap: 12,
              unknown: unknown,
              avatar: Hero(
                tag: 'content_banner',
                child: Avatar(
                  mxContent: room.avatar,
                  name: roomName,
                  size: 32,
                  identity: unknown
                      ? AvatarIdentity.unknown
                      : AvatarIdentity.known,
                ),
              ),
              name: roomName,
              subtitle: StreamBuilder(
                stream: room.client.onSyncStatus.stream,
                builder: (context, snapshot) {
                  final status =
                      room.client.onSyncStatus.value ??
                      const SyncStatusUpdate(SyncStatus.waitingForResponse);
                  final hide =
                      FluffyThemes.isColumnMode(context) ||
                      (room.client.onSync.value != null &&
                          status.status != SyncStatus.error &&
                          room.client.prevBatch != null);
                  return AnimatedSize(
                    duration: FluffyThemes.animationDuration,
                    child: hide
                        ? PresenceBuilder(
                            userId: room.directChatMatrixID,
                            builder: (context, presence) {
                              final lastActiveTimestamp =
                                  presence?.lastActiveTimestamp;
                              final style = TextStyle(fontSize: 11);
                              if (presence?.currentlyActive == true) {
                                return Text(
                                  L10n.of(context).currentlyActive,
                                  style: style,
                                );
                              }
                              if (lastActiveTimestamp != null) {
                                return Text(
                                  L10n.of(context).lastActiveAgo(
                                    lastActiveTimestamp.localizedTimeShort(
                                      context,
                                    ),
                                  ),
                                  style: style,
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          )
                        : Row(
                            children: [
                              SizedBox.square(
                                dimension: 10,
                                child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 1,
                                  value: status.progress,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  status.calcLocalizedString(context),
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
