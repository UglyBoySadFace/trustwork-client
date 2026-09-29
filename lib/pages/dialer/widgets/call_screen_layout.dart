import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// Non-floating call screen (Dark-2 / Dark-3 / Light-3): a logo bar over
/// `TOP_darkening`, a scrollable content column and the controls pinned to
/// the bottom. It paints no background; the dialer puts
/// `TrustworkBackground` (or the video) underneath.
///
/// Content order: [header], [belowHeader] (plan 13's consent card goes
/// here), [sharesCard], [primaryAction] ("Request more info"). Then, pinned
/// above [controls]: [secondaryAction] (the contact-only Message button),
/// right-aligned.
class CallScreenLayout extends StatelessWidget {
  final Widget? header;
  final List<Widget> belowHeader;
  final Widget? sharesCard;
  final Widget? primaryAction;
  final Widget? secondaryAction;
  final Widget? controls;

  /// Back arrow: minimizes the call to PiP. Hidden when null.
  final VoidCallback? onMinimize;

  const CallScreenLayout({
    this.header,
    this.belowHeader = const [],
    this.sharesCard,
    this.primaryAction,
    this.secondaryAction,
    this.controls,
    this.onMinimize,
    super.key,
  });

  // Dark-2 frame metrics (393x852, status bar 50).
  static const double barHeight = 48;

  /// Minimize (back arrow) slot at the bar's start. The call frames have no
  /// arrow, so it keeps its original 48pt slot.
  static const double minimizeSlotWidth = 48;
  static const double barToHeader = 28;
  static const double headerToShares = 33;
  static const double sharesWidth = 290;
  static const double sharesToAction = 16;
  static const double sectionGap = 20;
  static const double secondaryRightInset = 22;
  static const double secondaryToControls = 50;

  /// Width of `decline/answer`.
  static const double controlsWidth = 283;
  static const double minBottomInset = 35;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final l10n = L10n.of(context);

    final content = <Widget>[
      ?header,
      for (final w in belowHeader) ...[const SizedBox(height: sectionGap), w],
      if (sharesCard case final card?) ...[
        const SizedBox(height: headerToShares),
        SizedBox(width: sharesWidth, child: card),
      ],
      if (primaryAction case final action?) ...[
        const SizedBox(height: sharesToAction),
        action,
      ],
    ];

    return Column(
      children: [
        SizedBox(
          height: padding.top + barHeight,
          child: Stack(
            children: [
              TopFade(height: padding.top + barHeight),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: barHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: UpperNavBar.dividerColorFor(tokens),
                      ),
                    ),
                  ),
                  child: Stack(
                    children: [
                      const Center(child: TrustworkLogoAndName()),
                      if (onMinimize != null)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: minimizeSlotWidth,
                          child: IconButton(
                            key: const Key('CallScreenMinimize'),
                            tooltip: l10n.minimizeCall,
                            onPressed: onMinimize,
                            icon: TwIcon(
                              TwIcons.backArrow,
                              color: UpperNavBar.foregroundFor(
                                tokens,
                                brightness,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              top: barToHeader,
              left: 16 + padding.left,
              right: 16 + padding.right,
              bottom: sectionGap,
            ),
            child: Center(child: Column(children: content)),
          ),
        ),
        if (secondaryAction case final action?)
          Padding(
            padding: EdgeInsets.only(
              right: secondaryRightInset + padding.right,
              bottom: secondaryToControls,
            ),
            child: Align(alignment: Alignment.centerRight, child: action),
          ),
        if (controls case final controls?)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16 + padding.left),
            child: Center(child: controls),
          ),
        SizedBox(height: max(padding.bottom, minBottomInset)),
      ],
    );
  }
}
