import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/extra_id_stamps.dart';
import 'package:fluffychat/utils/groups/groups_service.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/room_status_extension.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/hover_builder.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../config/themes.dart';
import '../../utils/date_time_extension.dart';
import '../../widgets/avatar.dart';
import '../../widgets/matrix.dart';

class ChatListItem extends StatelessWidget {
  final Room room;
  final Room? space;
  final bool activeChat;
  final void Function(BuildContext context)? onLongPress;
  final void Function()? onForget;
  final void Function() onTap;
  final String? filter;

  const ChatListItem(
    this.room, {
    this.activeChat = false,
    required this.onTap,
    this.onLongPress,
    this.onForget,
    this.filter,
    this.space,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contactsCache = Matrix.of(context).contactsCache;

    final isMuted = room.pushRuleState != PushRuleState.notify;
    final typingText = room.getLocalizedTypingText(context);
    final lastEvent = room.lastEvent;
    final ownMessage = lastEvent?.senderId == room.client.userID;
    final directChatMatrixId = room.directChatMatrixID;
    final isDirectChat = directChatMatrixId != null;
    final pendingGroupInvite = GroupsService.instance.isPendingInvite(room.id);
    final backgroundColor = activeChat
        ? theme.colorScheme.secondaryContainer
        : null;
    final displayname = contactRequestRoomTitle(
      room,
      contactsCache,
      L10n.of(context),
    );
    final filter = this.filter;
    if (filter != null && !displayname.toLowerCase().contains(filter)) {
      return const SizedBox.shrink();
    }

    // Pending incoming contact request from a non-contact: the orange
    // "unknown" row. Its preview is the request itself, never message bodies.
    final pendingRequest = pendingIncomingContactRequest(room, contactsCache);

    // From someone acting for a business (Figma 1745:6051): the company
    // leads — square logo, its name, a teal "Business account – person"
    // line — instead of the orange unknown styling. A pending request still
    // previews the request only.
    final business = roomBusiness(room, contactsCache);
    final unknown = pendingRequest != null && business == null;
    final businessPerson = business == null
        ? null
        : pendingRequest != null
        ? pendingRequest.content.tryGet<String>('requester_display_name') ??
              displayname
        : contactsCache.label(directChatMatrixId ?? '');

    final needLastEventSender =
        lastEvent != null &&
        room.getState(EventTypes.RoomMember, lastEvent.senderId) == null;
    final space = this.space;
    final avatarSize = AvatarSize.list.dimension;

    return FutureBuilder(
      future: room.name.isEmpty ? room.loadHeroUsers() : null,
      builder: (context, _) => HoverBuilder(
        builder: (context, listTileHovered) => ContactListRow(
          selected: activeChat,
          onTap: onTap,
          onLongPress: () => onLongPress?.call(context),
          unknown: unknown,
          name: business?.name ?? displayname,
          avatar: business != null
              ? BusinessLogo(
                  key: const Key('ChatListBusinessLogo'),
                  logoUrl: business.logoUrl,
                  size: avatarSize,
                  client: room.client,
                )
              : HoverBuilder(
                  builder: (context, hovered) => AnimatedScale(
                    duration: FluffyThemes.animationDuration,
                    curve: FluffyThemes.animationCurve,
                    scale: hovered ? 1.1 : 1.0,
                    child: SizedBox(
                      width: avatarSize,
                      height: avatarSize,
                      child: Stack(
                        children: [
                          if (space != null)
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Avatar(
                                shapeBorder: RoundedSuperellipseBorder(
                                  side: BorderSide(
                                    width: 2,
                                    color:
                                        backgroundColor ??
                                        theme.colorScheme.surface,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppConfig.spaceBorderRadius * 0.75,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppConfig.spaceBorderRadius * 0.75,
                                ),
                                mxContent: space.avatar,
                                size: avatarSize * 0.75,
                                name: space.getLocalizedDisplayname(),
                                onTap: () => onLongPress?.call(context),
                              ),
                            ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Avatar(
                              shapeBorder: space == null
                                  ? room.isSpace
                                        ? RoundedSuperellipseBorder(
                                            side: BorderSide(
                                              width: 1,
                                              color: theme.dividerColor,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              AppConfig.spaceBorderRadius,
                                            ),
                                          )
                                        : null
                                  : RoundedRectangleBorder(
                                      side: BorderSide(
                                        width: 2,
                                        color:
                                            backgroundColor ??
                                            theme.colorScheme.surface,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        avatarSize,
                                      ),
                                    ),
                              borderRadius: room.isSpace
                                  ? BorderRadius.circular(
                                      AppConfig.spaceBorderRadius,
                                    )
                                  : null,
                              mxContent: room.avatar,
                              size: space != null
                                  ? avatarSize * 0.75
                                  : avatarSize,
                              name: displayname,
                              identity: unknown
                                  ? AvatarIdentity.unknown
                                  : AvatarIdentity.known,
                              unknownStyle: AvatarUnknownStyle.ringed,
                              presenceUserId: directChatMatrixId,
                              presenceBackgroundColor: backgroundColor,
                              onTap: () => onLongPress?.call(context),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () => onLongPress?.call(context),
                              child: AnimatedScale(
                                duration: FluffyThemes.animationDuration,
                                curve: FluffyThemes.animationCurve,
                                scale: listTileHovered ? 1.0 : 0.0,
                                child: Material(
                                  color: backgroundColor,
                                  borderRadius: BorderRadius.circular(16),
                                  child: const Icon(
                                    Icons.arrow_drop_down_circle_outlined,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          statusIcons: [
            if (isMuted) const Icon(Icons.notifications_off_outlined, size: 16),
            if (room.isFavourite)
              Icon(Icons.push_pin, size: 16, color: theme.colorScheme.primary),
          ],
          dateLabel: !room.isSpace && room.membership != Membership.invite
              ? room.latestEventReceivedTime.localizedTimeShort(context)
              : null,
          unreadCount: unknown ? 1 : 0,
          unreadBadge: unknown
              ? null
              : business != null && pendingRequest != null
              ? const UnreadBubble.count(1, business: true)
              : UnreadBubble(room: room, business: business != null),
          previewMaxLines: business != null ? 1 : 2,
          previewOverride: business != null
              ? _BusinessPreview(
                  person: businessPerson!,
                  preview: pendingRequest != null
                      ? Text(
                          _nonEmpty(
                                pendingRequest.content.tryGet<String>(
                                  'initial_message',
                                ),
                              ) ??
                              L10n.of(context).contactRequestListPreview,
                        )
                      : null,
                  room: room,
                )
              : unknown
              ? _ExtraIdPreview(
                  requestId: pendingRequest.content.tryGet<int>('request_id'),
                  preview: Text(
                    _nonEmpty(
                          pendingRequest.content.tryGet<String>(
                            'initial_message',
                          ),
                        ) ??
                        L10n.of(context).contactRequestListPreview,
                  ),
                )
              : Row(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .center,
                  children: <Widget>[
                    if (typingText.isEmpty &&
                        ownMessage &&
                        room.lastEvent?.status.isSending == true) ...[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    AnimatedSize(
                      clipBehavior: Clip.hardEdge,
                      duration: FluffyThemes.animationDuration,
                      curve: FluffyThemes.animationCurve,
                      child: typingText.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(right: 4.0),
                              child: Icon(
                                Icons.edit_outlined,
                                color: theme.colorScheme.secondary,
                                size: 16,
                              ),
                            )
                          : room.lastEvent?.relationshipType ==
                                RelationshipTypes.thread
                          ? Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: theme.colorScheme.outline,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppConfig.borderRadius,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              margin: const EdgeInsets.only(right: 4.0),
                              child: Row(
                                mainAxisSize: .min,
                                children: [
                                  Icon(
                                    Icons.message_outlined,
                                    size: 12,
                                    color: theme.colorScheme.outline,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(L10n.of(context).thread),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Expanded(
                      child: room.isSpace && room.membership == Membership.join
                          ? Text(
                              L10n.of(
                                context,
                              ).countChats(room.spaceChildren.length),
                            )
                          : typingText.isNotEmpty
                          ? Text(
                              typingText,
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                              ),
                              maxLines: 1,
                              softWrap: false,
                            )
                          : lastEvent?.type == 'com.trustwork.contact_request'
                          ? Text(L10n.of(context).contactRequestListPreview)
                          : lastEvent?.type == 'com.trustwork.group_invite'
                          ? Text(
                              L10n.of(context).groupInviteListPreview(
                                lastEvent!.content.tryGet<String>(
                                      'group_name',
                                    ) ??
                                    '',
                              ),
                            )
                          : lastEvent?.type ==
                                'com.trustwork.suggestion_created'
                          ? Text(
                              L10n.of(context).suggestionListPreview(
                                lastEvent!.content.tryGet<String>(
                                      'group_name',
                                    ) ??
                                    '',
                              ),
                            )
                          : FutureBuilder(
                              key: ValueKey(
                                '${lastEvent?.eventId}_${lastEvent?.type}_${lastEvent?.redacted}',
                              ),
                              // Sender name prefix is added manually below via
                              // contactsCache.label instead of the SDK's
                              // withSenderNamePrefix, which falls back to a
                              // formatted MXID localpart (Event.calcDisplayname)
                              // rather than the Trustwork contact's real name.
                              future: needLastEventSender
                                  ? lastEvent.calcLocalizedBody(
                                      MatrixLocals(L10n.of(context)),
                                      hideReply: true,
                                      hideEdit: true,
                                      plaintextBody: true,
                                      removeMarkdown: true,
                                    )
                                  : null,
                              initialData: lastEvent?.calcLocalizedBodyFallback(
                                MatrixLocals(L10n.of(context)),
                                hideReply: true,
                                hideEdit: true,
                                plaintextBody: true,
                                removeMarkdown: true,
                              ),
                              builder: (context, snapshot) {
                                final l10n = L10n.of(context);
                                var body = room.membership == Membership.invite
                                    ? room
                                              .getState(
                                                EventTypes.RoomMember,
                                                room.client.userID!,
                                              )
                                              ?.content
                                              .tryGet<String>('reason') ??
                                          (isDirectChat
                                              ? l10n.newChatRequest
                                              : l10n.inviteGroupChat)
                                    : pendingGroupInvite
                                    ? l10n.inviteGroupChat
                                    : snapshot.data ?? l10n.noMessagesYet;
                                final needsSenderPrefix =
                                    !isDirectChat ||
                                    directChatMatrixId != lastEvent?.senderId;
                                if (room.membership != Membership.invite &&
                                    !pendingGroupInvite &&
                                    needsSenderPrefix &&
                                    lastEvent != null &&
                                    lastEvent.type == EventTypes.Message &&
                                    Event.textOnlyMessageTypes.contains(
                                      lastEvent.messageType,
                                    )) {
                                  final senderName =
                                      lastEvent.senderId == room.client.userID
                                      ? l10n.you
                                      : contactsCache.label(lastEvent.senderId);
                                  body = '$senderName: $body';
                                }
                                return Text(
                                  body,
                                  style: TextStyle(
                                    decoration: room.lastEvent?.redacted == true
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
          trailingAction: onForget == null
              ? room.membership == Membership.invite
                    ? IconButton(
                        tooltip: L10n.of(context).declineInvitation,
                        icon: const Icon(Icons.delete_forever_outlined),
                        color: theme.colorScheme.error,
                        onPressed: () async {
                          final consent = await showOkCancelAlertDialog(
                            context: context,
                            title: L10n.of(context).declineInvitation,
                            message: L10n.of(context).areYouSure,
                            okLabel: L10n.of(context).yes,
                            isDestructive: true,
                          );
                          if (consent != OkCancelResult.ok) return;
                          if (!context.mounted) return;
                          await showFutureLoadingDialog(
                            context: context,
                            future: room.leave,
                          );
                        },
                      )
                    : pendingGroupInvite
                    ? IconButton(
                        tooltip: L10n.of(context).viewInvite,
                        icon: const Icon(Icons.mail_outline),
                        onPressed: () {
                          final groupId = GroupsService.instance
                              .findByMatrixRoomId(room.id)
                              ?.id;
                          if (groupId == null) return;
                          context.go('/rooms/group-invite/$groupId');
                        },
                      )
                    : null
              : IconButton(
                  icon: const Icon(Icons.delete_outlined),
                  onPressed: onForget,
                ),
        ),
      ),
    );
  }

  static String? _nonEmpty(String? value) =>
      value == null || value.trim().isEmpty ? null : value;
}

/// Preview of a pending request from an unknown number: "Via Extra ID:
/// <label>" (Figma 1739:4774) above [preview] when they reached me through
/// one of my Extra IDs, else just [preview].
class _ExtraIdPreview extends StatelessWidget {
  final int? requestId;
  final Widget preview;

  const _ExtraIdPreview({required this.requestId, required this.preview});

  /// Figma `Via Extra ID` blue (#8CA5DF).
  static const Color blue = Color(0xFF8CA5DF);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ExtraIdStamps.instance,
      builder: (context, _, _) {
        final stamp = ExtraIdStamps.instance[requestId];
        if (stamp == null) return preview;
        return DefaultTextStyle.merge(
          maxLines: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                key: const Key('ChatListExtraIdLine'),
                children: [
                  const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: blue,
                    size: 14,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      L10n.of(context).extraIdVia(stamp.label),
                      style: const TextStyle(
                        color: blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              preview,
            ],
          ),
        );
      },
    );
  }
}

/// Second and third line of a business row: the teal briefcase line, then
/// [preview] (the pending request) or the last message.
class _BusinessPreview extends StatelessWidget {
  final String person;
  final Widget? preview;
  final Room room;

  const _BusinessPreview({
    required this.person,
    required this.preview,
    required this.room,
  });

  /// Figma `Business Account - [Name and Surname]` teal (#5FC8C6).
  static const Color teal = Color(0xFF5FC8C6);

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final lastEvent = room.lastEvent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          key: const Key('ChatListBusinessLine'),
          children: [
            const TwIcon(TwIcons.briefcase, color: teal, size: 14),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                l10n.businessAccountOf(person),
                style: const TextStyle(color: teal),
              ),
            ),
          ],
        ),
        preview ??
            Text(
              lastEvent == null
                  ? l10n.noMessagesYet
                  : lastEvent.calcLocalizedBodyFallback(
                      MatrixLocals(l10n),
                      hideReply: true,
                      hideEdit: true,
                      plaintextBody: true,
                      removeMarkdown: true,
                    ),
            ),
      ],
    );
  }
}
