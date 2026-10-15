import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'settings_account.dart';

class SettingsAccountView extends StatelessWidget {
  final SettingsAccountController controller;

  const SettingsAccountView(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(L10n.of(context).account),
        automaticallyImplyLeading: !FluffyThemes.isColumnMode(context),
        centerTitle: FluffyThemes.isColumnMode(context),
      ),
      body: MaxWidthBody(
        child: Column(
          children: [
            ListTile(
              title: Text(L10n.of(context).myInfoTitle),
              onTap: () => context.go('/me'),
            ),
            for (final label in [
              L10n.of(context).reverify,
              L10n.of(context).subscription,
              L10n.of(context).linkedBusinessAccounts,
              L10n.of(context).linkedKidsAccounts,
            ])
              ListTile(
                title: Text(label),
                onTap: () => _showComingSoon(context),
              ),
            const Divider(),
            ListTile(
              iconColor: Colors.red,
              leading: const Icon(Icons.delete_outlined),
              title: Text(
                L10n.of(context).deleteAccount,
                style: const TextStyle(color: Colors.red),
              ),
              onTap: controller.deleteAccountAction,
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder for account features that aren't built yet.
void _showComingSoon(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(L10n.of(context).comingSoon)));
}
