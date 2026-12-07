import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher_string.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/switch_business_account.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../utils/fluffy_share.dart';
import 'chat_list.dart';

/// Entries of the chat list ⋮ menu, top to bottom. Settings comes last,
/// under a divider (Debugging 02: no Archive, no account row).
List<SettingsAction> chatListMenuActions({
  required bool showSpaces,
  required bool showDonate,
}) => [
  SettingsAction.newGroup,
  SettingsAction.setStatus,
  SettingsAction.invite,
  if (showSpaces) SettingsAction.spaces,
  if (showDonate) SettingsAction.support,
  SettingsAction.businessAccount,
  SettingsAction.settings,
];

class ClientChooserButton extends StatelessWidget {
  final ChatListController controller;

  const ClientChooserButton(this.controller, {super.key});

  List<PopupMenuEntry<SettingsAction>> _menuItems(BuildContext context) {
    final l10n = L10n.of(context);
    final actions = chatListMenuActions(
      // Phones have no spaces rail: spaces live in this menu.
      showSpaces:
          !FluffyThemes.isColumnMode(context) && controller.spaces.isNotEmpty,
      showDonate: Matrix.of(context).backgroundPush?.firebaseEnabled != true,
    );
    PopupMenuItem<SettingsAction> item(
      SettingsAction action,
      Widget icon,
      String label,
    ) => PopupMenuItem(
      value: action,
      child: Row(children: [icon, const SizedBox(width: 18), Text(label)]),
    );
    return [
      for (final action in actions)
        ...switch (action) {
          SettingsAction.newGroup => [
            item(
              action,
              const Icon(Icons.group_add_outlined),
              l10n.createGroup,
            ),
          ],
          SettingsAction.setStatus => [
            item(action, const Icon(Icons.edit_outlined), l10n.setStatus),
          ],
          SettingsAction.invite => [
            item(
              action,
              Icon(Icons.adaptive.share_outlined),
              l10n.inviteContact,
            ),
          ],
          SettingsAction.spaces => [
            item(action, const Icon(Icons.workspaces_outlined), l10n.spaces),
          ],
          SettingsAction.support => [
            item(
              action,
              const Icon(Icons.favorite, color: Colors.red),
              l10n.donate,
            ),
          ],
          // Figma `Menu`: its own block between two dividers. Reads "Switch
          // to personal account" while a business account is in use.
          SettingsAction.businessAccount => [
            const PopupMenuDivider(),
            item(
              action,
              // Figma `Menu` (1630:26326): fluent-mdl2 switch-user.
              const TwIcon(TwIcons.switchUser, size: 22),
              BusinessAccountsService.instance.active == null
                  ? l10n.businessUseAccount
                  : l10n.businessSwitchToPersonal,
            ),
          ],
          SettingsAction.settings => [
            const PopupMenuDivider(),
            item(action, const Icon(Icons.settings_outlined), l10n.settings),
          ],
        },
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Figma `3dots`: the avatar moved to the My Info tab.
    return Material(
      clipBehavior: Clip.hardEdge,
      borderRadius: BorderRadius.circular(99),
      color: Colors.transparent,
      child: PopupMenuButton<SettingsAction>(
        popUpAnimationStyle: FluffyThemes.isColumnMode(context)
            ? AnimationStyle.noAnimation
            : null, // https://github.com/flutter/flutter/issues/167180
        onSelected: (action) => _onSelected(action, context),
        itemBuilder: _menuItems,
        // Fits the nav bar's menu slot with the 3dots at their Figma size.
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          child: TwIcon(TwIcons.dotsVertical, size: UpperNavBar.menuIconSize),
        ),
      ),
    );
  }

  void _onSelected(SettingsAction action, BuildContext context) {
    switch (action) {
      case SettingsAction.newGroup:
        context.go('/rooms/newgroup');
      case SettingsAction.invite:
        FluffyShare.shareInviteLink(context);
      case SettingsAction.support:
        launchUrlString(AppConfig.donationUrl);
      case SettingsAction.spaces:
        controller.setActiveFilter(ActiveFilter.spaces);
      case SettingsAction.setStatus:
        controller.setStatus();
      case SettingsAction.businessAccount:
        unawaited(toggleBusinessAccount(context));
      case SettingsAction.settings:
        // Pushed over the Chats tab so back returns to the chat list.
        unawaited(context.push('/settings'));
    }
  }
}

enum SettingsAction {
  newGroup,
  setStatus,
  invite,
  support,
  spaces,
  businessAccount,
  settings,
}
