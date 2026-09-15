import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// My Info tab (`/me`). Placeholder body: plan 10 builds the own-profile page.
/// Until then it is the entry point to Settings, which left the chat list
/// menu.
class MyInfoPage extends StatelessWidget {
  const MyInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final fg = UpperNavBar.foregroundFor(tokens, Theme.of(context).brightness);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.logo,
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: ListView(
          children: [
            ListTile(
              key: const Key('MyInfoSettingsTile'),
              leading: TwIcon(TwIcons.settings, color: fg),
              title: Text(
                L10n.of(context).settings,
                style: tokens.nameList.copyWith(color: fg),
              ),
              trailing: TwIcon(TwIcons.chevronRight, color: fg),
              onTap: () => context.go('/rooms/settings'),
            ),
          ],
        ),
      ),
    );
  }
}
