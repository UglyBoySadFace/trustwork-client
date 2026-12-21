import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contact_rooms.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/groups/group_room_extension.dart';
import 'package:fluffychat/utils/groups/groups_service.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/trustwork_events.dart';

/// Returns the correct display title for [room], overriding SDK-generated names
/// for contact-request rooms where Matrix profiles are intentionally blank.
///
/// Rules:
/// - Pending CR room, I'm the sender   → the number I sent it to (their name is
///   hidden until they accept)
/// - Pending CR room, I'm the receiver → requester_display_name from event
/// - CR room, contact now accepted      → name from ContactsCache
/// - All other rooms                   → existing label / getLocalizedDisplayname
String contactRequestRoomTitle(Room room, ContactsCache cache, L10n l10n) {
  final crEvent = latestContactRequestEvent(room);

  if (crEvent != null) {
    final otherMxid = contactRequestPeer(crEvent) ?? '';

    if (otherMxid.isNotEmpty && cache.isContact(otherMxid)) {
      return cache.label(otherMxid);
    }

    if (crEvent.senderId == room.client.userID) {
      return otherMxid.isEmpty
          ? l10n.pendingRequest
          : visibleName(otherMxid, cache);
    }
    final requester = trustworkEventSender(crEvent, cache);
    // Sent on behalf of a company: say so, a bare name would read as a
    // private person.
    final business = contactRequestBusiness(crEvent);
    return business == null
        ? requester
        : l10n.businessRequestTitle(requester, business.name);
  }

  final group = GroupsService.instance.findByMatrixRoomId(room.id);
  if (group != null) return group.name;

  // A room made only to deliver a card (e.g. a group invite from someone I
  // don't know yet): the card says who it is from.
  final card = room.lastEvent;
  if (card != null &&
      card.senderId != room.client.userID &&
      trustworkCardEventTypes.contains(card.type) &&
      !room.isGroupRoom) {
    return trustworkEventSender(card, cache);
  }

  final partner = roomPartner(room);
  return partner != null
      ? visibleName(partner, cache)
      : room.getLocalizedDisplayname(MatrixLocals(l10n));
}

const String contactRequestEventType = 'com.trustwork.contact_request';

/// The other party of the contact request [crEvent]: who I asked, or who asked
/// me.
String? contactRequestPeer(Event crEvent) {
  final requester =
      crEvent.content.tryGet<String>('requester_matrix_id') ?? crEvent.senderId;
  return requester == crEvent.room.client.userID
      ? crEvent.content.tryGet<String>('target_matrix_id')
      : requester;
}

/// The company the requester of the contact request [crEvent] was acting for
/// when they sent it (the card's `business`), or null for a personal request.
ContactBusiness? contactRequestBusiness(Event crEvent) =>
    ContactBusiness.fromJson(crEvent.content['business']);

/// The company on the other side of [room]: an accepted business contact
/// (the server's word, from [cache]), or — while the request is still
/// pending — the company named on the incoming request's card.
ContactBusiness? roomBusiness(Room room, ContactsCache cache) {
  final accepted = cache.business(room.directChatMatrixID ?? '');
  if (accepted != null) return accepted;
  final pending = pendingIncomingContactRequest(room, cache);
  return pending == null ? null : contactRequestBusiness(pending);
}

/// Whether [event] says nothing about a contact request sent before it: a call
/// (e.g. a call-to-connect ring, `lib/utils/call_to_connect.dart`) or another
/// Trustwork card (asking the requester for more information). Only an
/// ordinary message shows that the request is history.
bool _leavesRequestOpen(Event event) =>
    event.type.startsWith('m.call.') || event.type.startsWith('com.trustwork.');

/// Contact-request events that are no longer a room's `lastEvent` because
/// calls or other Trustwork cards landed after them. Filled by [scan] from
/// the room's recent DB timeline.
abstract final class ContactRequestEventIndex {
  static final Map<String, Event> _latest = {};
  static final Map<String, String> _scannedLastEventIds = {};

  /// Bumped whenever a newer contact-request event is recorded, so lists can
  /// re-evaluate [pendingIncomingContactRequest].
  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// The newest recorded contact-request event of the room [roomId].
  static Event? latestFor(String roomId) => _latest[roomId];

  /// Records [event] if it is a contact request newer than the known one.
  static void record(Event event) {
    if (event.type != contactRequestEventType) return;
    final known = _latest[event.room.id];
    if (known != null && !event.originServerTs.isAfter(known.originServerTs)) {
      return;
    }
    _latest[event.room.id] = event;
    revision.value++;
  }

  /// Scans [room] once per `lastEvent` that may hide a request; no-op
  /// otherwise.
  static void ensureScanned(Room room) {
    final lastEvent = room.lastEvent;
    if (lastEvent == null || !_leavesRequestOpen(lastEvent)) return;
    // The request itself needs no index while it is the last event.
    if (lastEvent.type == contactRequestEventType) return;
    if (_scannedLastEventIds[room.id] == lastEvent.eventId) return;
    _scannedLastEventIds[room.id] = lastEvent.eventId;
    unawaited(scan(room));
  }

  /// Records the contact-request events among the last [limit] stored events
  /// of [room], decrypting where needed (same approach as the call-connect
  /// scan in `VoipPlugin`).
  static Future<void> scan(Room room, {int limit = 30}) async {
    try {
      final client = room.client;
      final events = await client.database.getEventList(room, limit: limit);
      for (var event in events) {
        if (event.type == EventTypes.Encrypted) {
          event =
              await client.encryption?.decryptRoomEvent(event, store: true) ??
              event;
        }
        record(event);
      }
    } catch (e, s) {
      Logs().w('[CONTACTS] contact request scan failed for ${room.id}', e, s);
    }
  }

  @visibleForTesting
  static void reset() {
    _latest.clear();
    _scannedLastEventIds.clear();
  }
}

/// The latest `com.trustwork.contact_request` of [room] that still describes
/// it: the `lastEvent`, or (when only calls and Trustwork cards came after
/// it) the newest one from room state or [ContactRequestEventIndex].
Event? latestContactRequestEvent(Room room) {
  final lastEvent = room.lastEvent;
  if (lastEvent?.type == contactRequestEventType) return lastEvent;
  if (lastEvent != null && !_leavesRequestOpen(lastEvent)) return null;
  final state = room.getState(contactRequestEventType);
  final candidates = [
    if (state is Event) state,
    ?ContactRequestEventIndex.latestFor(room.id),
  ];
  if (candidates.isEmpty) return null;
  return candidates.reduce(
    (a, b) => b.originServerTs.isAfter(a.originServerTs) ? b : a,
  );
}

/// The `com.trustwork.contact_request` event of [room] when it is an incoming
/// request from someone who is not yet a contact (the "unknown" chat-list
/// row, decision C3 (a)); otherwise null. Later `m.call.*` events (a
/// stranger's call-to-connect ring) don't hide the request.
Event? pendingIncomingContactRequest(Room room, ContactsCache cache) {
  final crEvent = latestContactRequestEvent(room);
  if (crEvent == null) return null;
  final myId = room.client.userID;
  if (crEvent.senderId == myId) return null;
  final requesterMxid =
      crEvent.content.tryGet<String>('requester_matrix_id') ?? crEvent.senderId;
  if (requesterMxid == myId || cache.isContact(requesterMxid)) return null;
  return crEvent;
}

/// Whether the local user may post ordinary content in [room].
/// False while [room] is a contact request addressed to us that we haven't
/// accepted: the server can't lock us out (we created the room), so the
/// client must (logic-map gate P1).
bool canSendInRoom(Room room, ContactsCache cache) =>
    room.canSendDefaultMessages &&
    pendingIncomingContactRequest(room, cache) == null;

/// Whether the local user may change the [eventType] state of [room] (name,
/// topic, pinned events, encryption). False while [room] is a contact
/// request addressed to us that we haven't accepted: the requester sees
/// those state events, so they would be a way to message them before
/// accepting (gate P1), and we have unlimited power as the room creator.
bool canChangeStateInRoom(Room room, ContactsCache cache, String eventType) =>
    room.canChangeStateEvent(eventType) &&
    pendingIncomingContactRequest(room, cache) == null;

/// What the chat header's status line says about the other side of a room
/// (logic-map gate L6).
enum ChatContactStatus {
  /// Groups, self-chat, the requester's own pending request and DMs
  /// with someone who isn't an accepted contact: no status line.
  none,

  /// A DM with an accepted contact: "(Verified)".
  verified,

  /// An incoming contact request that isn't accepted yet: orange
  /// "(unknown)".
  unknown,
}

/// The [ChatContactStatus] of [room]. Unknown uses the same rule as the chat
/// list, Calls and My Info ([pendingIncomingContactRequest]); verified is a
/// DM whose `m.direct` partner is in [cache].
ChatContactStatus chatContactStatus(Room room, ContactsCache cache) {
  if (pendingIncomingContactRequest(room, cache) != null) {
    return ChatContactStatus.unknown;
  }
  final partner = room.directChatMatrixID;
  if (partner != null &&
      partner != room.client.userID &&
      cache.isContact(partner)) {
    return ChatContactStatus.verified;
  }
  return ChatContactStatus.none;
}

/// [rooms] with pending incoming contact-request rooms moved to the top,
/// keeping the relative order within both groups.
List<Room> pinPendingContactRequests(List<Room> rooms, ContactsCache cache) {
  final pending = <Room>[];
  final others = <Room>[];
  for (final room in rooms) {
    (pendingIncomingContactRequest(room, cache) != null ? pending : others).add(
      room,
    );
  }
  return [...pending, ...others];
}
