import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/settings_switch_list_tile.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'settings_security.dart';

class SettingsSecurityView extends StatelessWidget {
  final SettingsSecurityController controller;

  const SettingsSecurityView(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(L10n.of(context).security),
        automaticallyImplyLeading: !FluffyThemes.isColumnMode(context),
        centerTitle: FluffyThemes.isColumnMode(context),
      ),
      body: ListTileTheme(
        iconColor: theme.colorScheme.onSurface,
        child: MaxWidthBody(
          child: Column(
            children: [
              ListTile(
                title: Text(
                  L10n.of(context).privacy,
                  style: TextStyle(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SettingsSwitchListTile.adaptive(
                title: L10n.of(context).sendTypingNotifications,
                subtitle: L10n.of(context).sendTypingNotificationsDescription,
                setting: AppSettings.sendTypingNotifications,
              ),
              SettingsSwitchListTile.adaptive(
                title: L10n.of(context).sendReadReceipts,
                subtitle: L10n.of(context).sendReadReceiptsDescription,
                setting: AppSettings.sendPublicReadReceipts,
              ),
              ListTile(
                trailing: const TwIcon(TwIcons.chevronRight),
                title: Text(L10n.of(context).blockedUsers),
                subtitle: Text(
                  L10n.of(context).thereAreCountUsersBlocked(
                    Matrix.of(context).client.ignoredUsers.length,
                  ),
                ),
                onTap: () => context.push('/settings/security/ignorelist'),
              ),
              if (Matrix.of(context).client.encryption != null) ...{
                if (PlatformInfos.isMobile)
                  ListTile(
                    trailing: const TwIcon(TwIcons.chevronRight),
                    title: Text(L10n.of(context).appLock),
                    subtitle: Text(L10n.of(context).appLockDescription),
                    onTap: controller.setAppLockAction,
                  ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
