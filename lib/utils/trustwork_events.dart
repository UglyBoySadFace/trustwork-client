import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';

const String dataRequestEventType = 'com.trustwork.data_request';
const String groupInviteEventType = 'com.trustwork.group_invite';
const String suggestionCreatedEventType = 'com.trustwork.suggestion_created';
const String businessInviteEventType = 'com.trustwork.business_invite';

/// The Trustwork cards people see in a chat, in its chat-list preview and in
/// notifications. The Matrix SDK doesn't know them: without the texts below
/// it says "User sent a com.trustwork.… event".
const Set<String> trustworkCardEventTypes = {
  contactRequestEventType,
  contactAcceptedEventType,
  dataRequestEventType,
  groupInviteEventType,
  suggestionCreatedEventType,
  businessInviteEventType,
};

/// The `reason` of the invites the middleware sends and accepts on the
/// user's behalf (`MatrixService.AUTO_INVITE_REASON`).
const String autoInviteReason = 'com.trustwork.auto_invite';

/// Whether [event] is nothing to notify [localUserId] about:
/// - a group invite for somebody else in the room,
/// - an invite that only results from what they did themselves (sent a
///   contact request, joined a group),
/// - their request being accepted in the call they are on.
bool isSilentEvent(Event event, String? localUserId) => switch (event.type) {
  groupInviteEventType => switch (event.content.tryGet<String>(
    'invitee_matrix_id',
  )) {
    // Malformed: rather notify than swallow a real invite.
    null => false,
    final invitee => invitee != localUserId,
  },
  EventTypes.RoomMember =>
    event.stateKey == localUserId &&
        event.content['membership'] == 'invite' &&
        event.content['reason'] == autoInviteReason,
  contactAcceptedEventType => event.content[contactAcceptedInCallKey] == true,
  _ => false,
};

/// The name of [mxid] as I may see it: my contact's name, else the Trustwork
/// number. People who aren't contacts stay a number until they say who they
/// are, and a raw Matrix ID is never shown.
String visibleName(String mxid, ContactsCache cache) {
  final name = cache.displayName(mxid);
  if (name != null && name.isNotEmpty) return name;
  final number = formatTrustworkId(mxid);
  return number.isEmpty ? mxid : number;
}

/// Who the card [event] is from. A card may name its sender itself (the
/// requester, a group's admin), which is all there is while a push arrives
/// before the room has synced.
String trustworkEventSender(Event event, ContactsCache cache) {
  if (cache.isContact(event.senderId)) return cache.label(event.senderId);
  final named = switch (event.type) {
    contactRequestEventType => event.content.tryGet<String>(
      'requester_display_name',
    ),
    groupInviteEventType => event.content.tryGet<String>('admin_display_name'),
    suggestionCreatedEventType => event.content.tryGet<String>(
      'suggester_display_name',
    ),
    _ => null,
  };
  return named == null || named.isEmpty
      ? visibleName(event.senderId, cache)
      : named;
}

/// Title and body of the notification about the Trustwork card [event], or
/// null for any other event.
({String title, String body})? trustworkNotification(
  Event event,
  ContactsCache cache,
  L10n l10n,
) {
  if (!trustworkCardEventTypes.contains(event.type)) return null;
  final sender = trustworkEventSender(event, cache);
  final content = event.content;
  final groupName = content.tryGet<String>('group_name') ?? '';
  return switch (event.type) {
    contactRequestEventType => (
      title: switch (contactRequestBusiness(event)) {
        // Sent on behalf of a company: say so, a bare name would read as a
        // private person.
        final business? => l10n.businessRequestTitle(sender, business.name),
        null => sender,
      },
      body: switch (content.tryGet<String>('initial_message')?.trim()) {
        null || '' => l10n.notifyContactRequest,
        final message => l10n.notifyContactRequestMessage(message),
      },
    ),
    contactAcceptedEventType => (
      title: sender,
      body: l10n.notifyContactAccepted,
    ),
    dataRequestEventType => (title: sender, body: l10n.notifyDataRequest),
    groupInviteEventType => (
      title: sender,
      body: l10n.groupInviteCardInvitedYou(sender, groupName),
    ),
    suggestionCreatedEventType => (
      title: sender,
      body: switch (content.tryGet<String>('suggested_display_name')) {
        null || '' => l10n.suggestionListPreview(groupName),
        final suggested => l10n.suggestionBodyKnown(
          sender,
          suggested,
          groupName,
        ),
      },
    ),
    businessInviteEventType => (
      title: sender,
      body: l10n.businessInviteCard(
        content.tryGet<String>('business_name') ?? '',
      ),
    ),
    _ => null,
  };
}

/// The chat list's preview of the Trustwork card [event], or null for any
/// other event.
String? trustworkEventPreview(Event event, L10n l10n) {
  final own = event.senderId == event.room.client.userID;
  final content = event.content;
  return switch (event.type) {
    contactRequestEventType =>
      own ? l10n.contactRequestSentPreview : l10n.contactRequestListPreview,
    contactAcceptedEventType => l10n.connectionRequestAccepted,
    dataRequestEventType =>
      own ? l10n.dataRequestSentWaiting : l10n.notifyDataRequest,
    groupInviteEventType => l10n.groupInviteListPreview(
      content.tryGet<String>('group_name') ?? '',
    ),
    suggestionCreatedEventType => l10n.suggestionListPreview(
      content.tryGet<String>('group_name') ?? '',
    ),
    businessInviteEventType => l10n.businessInviteListPreview(
      content.tryGet<String>('business_name') ?? '',
    ),
    _ => null,
  };
}
