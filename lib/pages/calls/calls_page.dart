import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// Calls tab (`/calls`). Placeholder body: plan 09 fills in the call history.
class CallsPage extends StatelessWidget {
  const CallsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.logo,
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: Center(
          child: Text(
            L10n.of(context).noCallsYet,
            style: tokens.nameList.copyWith(color: tokens.neutralLight),
          ),
        ),
      ),
    );
  }
}
