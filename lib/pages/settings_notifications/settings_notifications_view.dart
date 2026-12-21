import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/settings_notifications/push_rule_extensions.dart';
import 'package:fluffychat/utils/trustwork_push_rules.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import '../../widgets/matrix.dart';
import 'settings_notifications.dart';

/// "Mute all" plus the rules for calls and messages: shown first, under
/// their own heading, wherever the server lists them.
const _mainRuleIds = [
  '.m.rule.master',
  '.m.rule.call',
  '.m.rule.room_one_to_one',
  '.m.rule.message',
];

/// Server default rules that mean nothing to a Trustwork user. They stay
/// active on the server, they're just not offered as a toggle.
const _hiddenRuleIds = {
  // Not a choice: it only keeps people from being told about their own request.
  autoInvitePushRuleId,
  '.m.rule.suppress_notices',
  '.m.rule.invite_for_me',
  '.m.rule.member_event',
  '.m.rule.is_room_mention',
  '.m.rule.roomnotif',
  '.m.rule.tombstone',
  '.m.rule.room_server_acl',
  '.m.rule.room.server_acl',
  '.m.rule.suppress_edits',
  // Switched together with their plain twins (`linkedPushRuleIds`).
  '.m.rule.encrypted',
  '.m.rule.encrypted_room_one_to_one',
  '.im.vector.jitsi',
};

class SettingsNotificationsView extends StatelessWidget {
  final SettingsNotificationsController controller;

  const SettingsNotificationsView(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final pushRules = Matrix.of(context).client.globalPushRules;
    final mainRules = [
      for (final ruleId in _mainRuleIds)
        ?[
          ...?pushRules?.override,
          ...?pushRules?.underride,
        ].where((rule) => rule.ruleId == ruleId).firstOrNull,
    ];
    bool isListed(PushRule rule) =>
        !_hiddenRuleIds.contains(rule.ruleId) &&
        !_mainRuleIds.contains(rule.ruleId);
    final pushCategories = [
      if (mainRules.isNotEmpty)
        (title: L10n.of(context).mainNotificationSettings, rules: mainRules),
      for (final (kind, rules) in [
        (PushRuleKind.override, pushRules?.override),
        (PushRuleKind.content, pushRules?.content),
        (PushRuleKind.sender, pushRules?.sender),
        (PushRuleKind.underride, pushRules?.underride),
      ])
        if (rules?.any(isListed) ?? false)
          (
            title: kind.localized(L10n.of(context)),
            rules: rules!.where(isListed).toList(),
          ),
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !FluffyThemes.isColumnMode(context),
        centerTitle: FluffyThemes.isColumnMode(context),
        title: Text(L10n.of(context).notifications),
      ),
      body: MaxWidthBody(
        child: StreamBuilder(
          stream: Matrix.of(context).client.onSync.stream.where(
            (syncUpdate) =>
                syncUpdate.accountData?.any(
                  (accountData) => accountData.type == 'm.push_rules',
                ) ??
                false,
          ),
          builder: (BuildContext context, _) {
            final theme = Theme.of(context);
            return SelectionArea(
              child: Column(
                children: [
                  if (pushRules != null)
                    for (final category in pushCategories) ...[
                      ListTile(
                        title: Text(
                          category.title,
                          style: TextStyle(
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      for (final rule in category.rules)
                        ListTile(
                          title: Text(rule.getPushRuleName(L10n.of(context))),
                          subtitle: Text(
                            rule.getPushRuleDescription(L10n.of(context)),
                          ),
                          trailing: Switch.adaptive(
                            value: rule.enabled,
                            onChanged: controller.isLoading
                                ? null
                                : rule.ruleId != '.m.rule.master' &&
                                      Matrix.of(
                                        context,
                                      ).client.allPushNotificationsMuted
                                ? null
                                : (_) => controller.togglePushRule(
                                    pushRules,
                                    rule,
                                  ),
                          ),
                        ),
                      Divider(color: theme.dividerColor),
                    ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
