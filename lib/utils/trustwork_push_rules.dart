import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/trustwork_events.dart';

/// Trustwork custom room events (`com.trustwork.*`) that middleware bots can
/// post unencrypted into an otherwise-encrypted DM/group room. The homeserver's
/// default push rules only match `m.room.message` / `m.room.encrypted`, so an
/// unencrypted custom-typed event never matches any rule and the server never
/// sends a push for it — the client-side pipeline in push_helper.dart is never
/// even invoked. Provisioning one override rule per type below makes the
/// server notify on these regardless of encryption state.
const _notifiableTrustworkEventTypes = <String>[
  contactRequestEventType,
  contactAcceptedEventType,
  dataRequestEventType,
  groupInviteEventType,
  suggestionCreatedEventType,
  businessInviteEventType,
];

/// The rule that mutes invites the middleware accepts on the user's behalf.
/// Without it the sender of a contact request is notified that the person
/// they just asked "invited" them.
const String autoInvitePushRuleId = autoInviteReason;

/// Ensures an override push rule exists for each Trustwork custom event type
/// so the homeserver actually sends a push for them, and the one that mutes
/// automatic invites. Safe to call on every start and login — skips rules
/// that already exist (checked against the cached `m.push_rules` account
/// data), and a redundant PUT for one whose account data hasn't synced yet is
/// a harmless idempotent upsert.
Future<void> ensureTrustworkPushRules(Client client) async {
  if (!client.isLogged()) return;
  final existingRuleIds = client.globalPushRules?.override
          ?.map((rule) => rule.ruleId)
          .toSet() ??
      <String>{};

  if (!existingRuleIds.contains(autoInvitePushRuleId)) {
    try {
      await client.setPushRule(
        PushRuleKind.override,
        autoInvitePushRuleId,
        [],
        conditions: [
          PushCondition(
            kind: 'event_match',
            key: 'type',
            pattern: EventTypes.RoomMember,
          ),
          PushCondition(
            kind: 'event_match',
            key: 'content.reason',
            pattern: autoInviteReason,
          ),
        ],
      );
    } catch (e, s) {
      Logs().w('[PUSH] failed to mute automatic invites', e, s);
    }
  }

  for (final type in _notifiableTrustworkEventTypes) {
    if (existingRuleIds.contains(type)) continue;
    try {
      await client.setPushRule(
        PushRuleKind.override,
        type,
        [
          'notify',
          {'set_tweak': 'sound', 'value': 'default'},
        ],
        conditions: [
          PushCondition(kind: 'event_match', key: 'type', pattern: type),
        ],
      );
    } catch (e, s) {
      Logs().w('[PUSH] failed to provision push rule for $type', e, s);
    }
  }
}
