import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// `BG_Grad_DarkBlue` / `LightApp_BG_Grad`: the app background behind the tab
/// shell, chat list, chat and the tab pages. Fills its parent when [child] is
/// null.
class TrustworkBackground extends StatelessWidget {
  final Widget? child;

  const TrustworkBackground({this.child, super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(gradient: TrustworkTokens.of(context).bgGrad),
    child: child ?? const SizedBox.expand(),
  );
}
