import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/utils/show_work_in_progress.dart';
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
              // Pushed inside Settings so back returns here, not to the tab.
              onTap: () => context.push('/settings/account/my-info'),
            ),
            ListTile(
              key: const Key('AccountLinkedBusinessAccounts'),
              title: Text(L10n.of(context).linkedBusinessAccounts),
              onTap: () => context.push(businessAccountsPath),
            ),
            for (final label in [
              L10n.of(context).reverify,
              L10n.of(context).subscription,
              L10n.of(context).linkedKidsAccounts,
            ])
              ListTile(
                title: Text(label),
                onTap: () => showWorkInProgress(context),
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
