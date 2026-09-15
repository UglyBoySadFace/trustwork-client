import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// The three main tabs of the app shell, in bar order.
enum BottomTab { calls, chats, myInfo }

/// Figma `Bottom:NAV_new`: Calls / Chats / My Info on `Dark_NavBar:bottom` /
/// `Light_NavBar_bottom`. Pure view: the caller owns navigation.
class BottomNavNew extends StatelessWidget {
  final BottomTab current;
  final ValueChanged<BottomTab> onSelect;

  /// Unread rooms shown on the Chats tab; 0 hides the pill.
  final int chatsBadge;

  const BottomNavNew({
    required this.current,
    required this.onSelect,
    this.chatsBadge = 0,
    super.key,
  });

  /// Bar height in `Testing_only` (without the home-indicator inset).
  static const double height = 59;

  /// Keeps the outer tab centres at 56 from the edges of the 393 frame.
  static const double horizontalPadding = 16;

  static TwIconData iconFor(BottomTab tab) => switch (tab) {
    BottomTab.calls => TwIcons.call,
    BottomTab.chats => TwIcons.chatIco,
    BottomTab.myInfo => TwIcons.userCircle,
  };

  static String labelFor(BottomTab tab, L10n l10n) => switch (tab) {
    BottomTab.calls => l10n.tabCalls,
    BottomTab.chats => l10n.tabChats,
    BottomTab.myInfo => l10n.tabMyInfo,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    return ColoredBox(
      color: tokens.navBarBottom,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final tab in BottomTab.values)
                NavTabButton(
                  icon: iconFor(tab),
                  label: labelFor(tab, l10n),
                  selected: tab == current,
                  badge: tab == BottomTab.chats ? chatsBadge : 0,
                  onTap: () => onSelect(tab),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma `Calls/Chats/My Info Button DM` (+ `LIGHTApp_` variants): icon over
/// a `Btn_names_TXT` label. On = white (dark) / navy (light), Off = grey.
///
/// `Btn_HGL_shape` (45x36 pill in `Btn_HGL_coloring`) is invisible in every
/// exported frame, so it is drawn only as press feedback.
class NavTabButton extends StatefulWidget {
  final TwIconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback? onTap;

  const NavTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    this.badge = 0,
    this.onTap,
    super.key,
  });

  static const double width = 80;
  static const double iconSize = 24;
  static const Size highlightSize = Size(45, 36);
  static const double highlightAlpha = 0.12;

  static Color colorFor(
    TrustworkTokens tokens,
    Brightness brightness, {
    required bool selected,
  }) => !selected
      ? tokens.neutralLight
      : brightness == Brightness.dark
      ? tokens.white
      : tokens.onSurfaceStrong;

  static Color highlightColorFor(
    TrustworkTokens tokens,
    Brightness brightness,
  ) => colorFor(
    tokens,
    brightness,
    selected: true,
  ).withValues(alpha: highlightAlpha);

  @override
  State<NavTabButton> createState() => _NavTabButtonState();
}

class _NavTabButtonState extends State<NavTabButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final color = NavTabButton.colorFor(
      tokens,
      brightness,
      selected: widget.selected,
    );
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: SizedBox(
          width: NavTabButton.width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: NavTabButton.highlightSize.width,
                height: NavTabButton.highlightSize.height,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (_pressed)
                      DecoratedBox(
                        key: const Key('NavTabButtonHighlight'),
                        decoration: BoxDecoration(
                          color: NavTabButton.highlightColorFor(
                            tokens,
                            brightness,
                          ),
                          borderRadius: BorderRadius.circular(
                            tokens.radiusPill,
                          ),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    TwIcon(
                      widget.icon,
                      color: color,
                      size: NavTabButton.iconSize,
                    ),
                    if (widget.badge > 0)
                      Positioned(
                        top: 2,
                        right: 4,
                        child: UnreadBubble.count(widget.badge),
                      ),
                  ],
                ),
              ),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.btnNamesTxt.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
