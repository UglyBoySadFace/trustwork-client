import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:url_launcher/url_launcher_string.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../utils/fluffy_share.dart';
import 'chat_list.dart';

class ClientChooserButton extends StatelessWidget {
  final ChatListController controller;

  const ClientChooserButton(this.controller, {super.key});

  List<PopupMenuEntry<Object>> _bundleMenuItems(BuildContext context) {
    final matrix = Matrix.of(context);
    final bundles = matrix.accountBundles.keys.toList()
      ..sort(
        (a, b) => a!.isValidMatrixId == b!.isValidMatrixId
            ? 0
            : a.isValidMatrixId && !b.isValidMatrixId
            ? -1
            : 1,
      );
    return <PopupMenuEntry<Object>>[
      PopupMenuItem(
        value: SettingsAction.newGroup,
        child: Row(
          children: [
            const Icon(Icons.group_add_outlined),
            const SizedBox(width: 18),
            Text(L10n.of(context).createGroup),
          ],
        ),
      ),
      PopupMenuItem(
        value: SettingsAction.setStatus,
        child: Row(
          children: [
            const Icon(Icons.edit_outlined),
            const SizedBox(width: 18),
            Text(L10n.of(context).setStatus),
          ],
        ),
      ),
      PopupMenuItem(
        value: SettingsAction.invite,
        child: Row(
          children: [
            Icon(Icons.adaptive.share_outlined),
            const SizedBox(width: 18),
            Text(L10n.of(context).inviteContact),
          ],
        ),
      ),
      PopupMenuItem(
        value: SettingsAction.archive,
        child: Row(
          children: [
            const Icon(Icons.archive_outlined),
            const SizedBox(width: 18),
            Text(L10n.of(context).archive),
          ],
        ),
      ),
      // Phones have no spaces rail: spaces live in this menu.
      if (!FluffyThemes.isColumnMode(context)) ...[
        if (controller.spaces.isNotEmpty)
          PopupMenuItem(
            value: SettingsAction.spaces,
            child: Row(
              children: [
                const Icon(Icons.workspaces_outlined),
                const SizedBox(width: 18),
                Text(L10n.of(context).spaces),
              ],
            ),
          ),
      ],
      if (Matrix.of(context).backgroundPush?.firebaseEnabled != true)
        PopupMenuItem(
          value: SettingsAction.support,
          child: Row(
            children: [
              const Icon(Icons.favorite, color: Colors.red),
              const SizedBox(width: 18),
              Text(L10n.of(context).donate),
            ],
          ),
        ),
      PopupMenuItem(
        value: SettingsAction.settings,
        child: Row(
          children: [
            const Icon(Icons.settings_outlined),
            const SizedBox(width: 18),
            Text(L10n.of(context).settings),
          ],
        ),
      ),
      const PopupMenuDivider(),
      for (final bundle in bundles) ...[
        if (matrix.accountBundles[bundle]!.length != 1 ||
            matrix.accountBundles[bundle]!.single!.userID != bundle)
          PopupMenuItem(
            value: null,
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  bundle!,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.titleMedium!.color,
                    fontSize: 14,
                  ),
                ),
                const Divider(height: 1),
              ],
            ),
          ),
        ...matrix.accountBundles[bundle]!
            .whereType<Client>()
            .where((client) => client.isLogged())
            .map(
              (client) => PopupMenuItem(
                value: client,
                child: FutureBuilder<Profile?>(
                  future: client.fetchOwnProfile(),
                  builder: (context, snapshot) {
                    final name = Matrix.of(context).trustworkDisplayName ??
                        snapshot.data?.displayName ??
                        client.userID!.localpart!;
                    return Row(
                      children: [
                        Avatar(
                          mxContent: snapshot.data?.avatarUrl,
                          name: name,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => controller.editBundlesForAccount(
                          client.userID,
                          bundle,
                        ),
                      ),
                      ],
                    );
                  },
                ),
              ),
            ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Figma `3dots`: the avatar moved to the My Info tab.
    return Material(
      clipBehavior: Clip.hardEdge,
      borderRadius: BorderRadius.circular(99),
      color: Colors.transparent,
      child: PopupMenuButton<Object>(
        popUpAnimationStyle: FluffyThemes.isColumnMode(context)
            ? AnimationStyle.noAnimation
            : null, // https://github.com/flutter/flutter/issues/167180
        onSelected: (o) => _clientSelected(o, context),
        itemBuilder: _bundleMenuItems,
        // Fits the nav bar's menu slot with the 3dots at their Figma size.
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          child: TwIcon(TwIcons.dotsVertical, size: UpperNavBar.menuIconSize),
        ),
      ),
    );
  }

  void _clientSelected(Object object, BuildContext context) async {
    if (object is Client) {
      controller.setActiveClient(object);
    } else if (object is String) {
      controller.setActiveBundle(object);
    } else if (object is SettingsAction) {
      switch (object) {
        case SettingsAction.newGroup:
          context.go('/rooms/newgroup');
          break;
        case SettingsAction.invite:
          FluffyShare.shareInviteLink(context);
          break;
        case SettingsAction.support:
          launchUrlString(AppConfig.donationUrl);
          break;
        case SettingsAction.spaces:
          controller.setActiveFilter(ActiveFilter.spaces);
          break;
        case SettingsAction.archive:
          context.go('/rooms/archive');
          break;
        case SettingsAction.setStatus:
          controller.setStatus();
          break;
        case SettingsAction.settings:
          // Pushed over the Chats tab so back returns to the chat list.
          unawaited(context.push('/settings'));
          break;
      }
    }
  }
}

enum SettingsAction {
  newGroup,
  setStatus,
  invite,
  support,
  archive,
  spaces,
  settings,
}
