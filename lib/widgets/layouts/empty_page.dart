import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

class EmptyPage extends StatelessWidget {
  static const double _width = 400;
  const EmptyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final width = min(MediaQuery.sizeOf(context).width, EmptyPage._width) / 2;
    final theme = Theme.of(context);
    return Scaffold(
      // Add invisible appbar to make status bar on Android tablets bright.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        alignment: Alignment.center,
        child: TwIcon(
          TwIcons.trustworkShield,
          color: theme.colorScheme.surfaceContainerHigh,
          size: width,
        ),
      ),
    );
  }
}
