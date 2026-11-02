import 'package:flutter/material.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/trustwork_logo_and_name.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Figma `Upper NavBar` rows, top to bottom.
enum UpperNavBarVariant {
  /// Centred logo, no actions.
  logo,

  /// Left logo + search + menu.
  logoSearch,

  /// [UpperNavBar.searchField] fills the bar.
  search,

  /// Back arrow + title + call + menu.
  sectionHead,

  /// Settings gear + title + call + menu.
  settingsHead,

  /// Back arrow + title + menu (never shows a call action).
  sectionHeadPlain,

  /// Avatar/name combo (orange unknown styling) + call + menu.
  unknownContact,

  /// Avatar/name combo + call + menu.
  contact,
}

/// Figma `Upper NavBar` / `Light:Upper NavBar`.
///
/// Builds a Material [AppBar] (use as `Scaffold.appBar`) or, via [sliver], a
/// [SliverAppBar]. Optional actions are hidden when their callback/widget is
/// null.
class UpperNavBar extends StatelessWidget implements PreferredSizeWidget {
  final UpperNavBarVariant variant;
  final String? title;

  /// Replaces the title slot, typically an `AvatarNameCombo` for the contact
  /// variants.
  final Widget? leading;

  /// Shows the back arrow (back/section/contact variants).
  final VoidCallback? onBack;

  /// Replaces the default back arrow (e.g. a badge-wrapped or close button).
  final Widget? backButton;
  final VoidCallback? onSearch;
  final VoidCallback? onCall;

  /// Trailing overflow menu, e.g. a [PopupMenuButton].
  final Widget? menu;

  /// Content of the [UpperNavBarVariant.search] variant.
  final Widget? searchField;

  /// Placed between the primary action (search/call) and [menu].
  final List<Widget> extraActions;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? titleSpacing;
  final bool showDivider;

  const UpperNavBar({
    required this.variant,
    this.title,
    this.leading,
    this.onBack,
    this.backButton,
    this.onSearch,
    this.onCall,
    this.menu,
    this.searchField,
    this.extraActions = const [],
    this.bottom,
    this.backgroundColor,
    this.foregroundColor,
    this.titleSpacing,
    this.showDivider = true,
    super.key,
  });

  /// Row height. Figma draws 48; Debugging 02 asked for a WhatsApp/Signal
  /// sized bar, so phones get 60.
  static const double height = 60;

  /// Kept from the legacy column-mode app bar rule (`themes.dart`).
  static const double columnModeHeight = 72;

  /// Divider under the bar: `Dark Motif Blue` at 30%.
  static const double dividerAlpha = 0.3;

  /// Back-arrow slot width; the title follows it directly. The 24px arrow
  /// box centred in it puts the glyph at x 10 and a title at x 38, as in
  /// Figma (`BackArrow` at 10, `Section Head` at 38.2).
  static const double leadingWidth = 48;

  /// Width of each trailing slot: the primary action (search/call) and the
  /// menu.
  static const double actionSlotWidth = 48;

  /// Space after the menu slot. With [actionSlotWidth] slots on a 393pt row
  /// the primary glyph lands at x 323–343 and the 3dots at 368.5–373.5
  /// (Figma 323–343 and 368–373).
  static const double actionsEndPadding = 3;

  /// `CALL` / `Search` glyph box (Figma 20, enlarged with the bar).
  static const double actionIconSize = 24;

  /// Bar title size (Figma `Heads` is 16, enlarged with the bar).
  static const double titleFontSize = 20;

  /// Logo scale in the logo variants.
  static const double logoScale = 1.2;

  /// Figma `3dots`: three 5px dots at a 9px pitch, 5×23 overall. Render
  /// [TwIcons.dotsVertical] at this size to get it 1:1.
  static const double menuIconSize = 23;

  static double heightFor(BuildContext context) =>
      FluffyThemes.isColumnMode(context) ? columnModeHeight : height;

  /// [heightFor] without a context, for [preferredSize]: the Scaffold reads
  /// that before the bar builds. Column mode follows the window width, as
  /// [FluffyThemes.isColumnMode] does through the root MediaQuery.
  static double heightForWindow() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = dispatcher.implicitView ?? dispatcher.views.firstOrNull;
    if (view == null) return height;
    final width = view.physicalSize.width / view.devicePixelRatio;
    return FluffyThemes.isColumnModeByWidth(width) ? columnModeHeight : height;
  }

  /// Icon and title colour: `Dark Motif White` in dark, `Dark Motif Blue` in
  /// light.
  static Color foregroundFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark ? tokens.motifWhite : tokens.motifBlue;

  static Color dividerColorFor(TrustworkTokens tokens) =>
      tokens.motifBlue.withValues(alpha: dividerAlpha);

  @override
  Size get preferredSize =>
      Size.fromHeight(heightForWindow() + (bottom?.preferredSize.height ?? 0));

  /// Same bar as a [SliverAppBar].
  Widget sliver({bool floating = true, bool pinned = false}) =>
      _UpperNavBarSliver(bar: this, floating: floating, pinned: pinned);

  _UpperNavBarParts _parts(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = TrustworkTokens.of(context);
    final fg = foregroundColor ?? foregroundFor(tokens, theme.brightness);
    final titleStyle = tokens.heads.copyWith(
      color: fg,
      fontSize: titleFontSize,
    );
    final l10n = L10n.of(context);

    Widget? back() =>
        backButton ??
        (onBack == null ? null : UpperNavBarBackButton(onPressed: onBack));

    Widget? callAction() => onCall == null
        ? null
        : _ActionSlot(
            onPressed: onCall!,
            icon: TwIcons.call,
            tooltip: l10n.placeCall,
          );

    Widget? menuSlot() => menu == null
        ? null
        : SizedBox(
            width: actionSlotWidth,
            child: Center(child: menu),
          );

    Widget? titleText() => title == null
        ? null
        : Text(
            title!,
            style: titleStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );

    final Widget? leadingSlot;
    final Widget? titleSlot;
    final List<Widget> actions;
    var center = false;

    switch (variant) {
      case UpperNavBarVariant.logo:
        leadingSlot = null;
        titleSlot = const TrustworkLogoAndName(scale: logoScale);
        center = true;
        actions = extraActions;
      case UpperNavBarVariant.logoSearch:
        leadingSlot = null;
        titleSlot = const TrustworkLogoAndName(scale: logoScale);
        actions = [
          if (onSearch != null)
            _ActionSlot(
              onPressed: onSearch!,
              icon: TwIcons.search,
              tooltip: l10n.search,
            ),
          ...extraActions,
          ?menuSlot(),
        ];
      case UpperNavBarVariant.search:
        leadingSlot = null;
        titleSlot = searchField;
        actions = extraActions;
      case UpperNavBarVariant.settingsHead:
        leadingSlot = back();
        titleSlot =
            leading ??
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TwIcon(TwIcons.settings, color: fg),
                const SizedBox(width: 12),
                if (titleText() case final text?) Flexible(child: text),
              ],
            );
        actions = [?callAction(), ...extraActions, ?menuSlot()];
      case UpperNavBarVariant.sectionHead:
      case UpperNavBarVariant.unknownContact:
      case UpperNavBarVariant.contact:
        leadingSlot = back();
        titleSlot = leading ?? titleText();
        actions = [?callAction(), ...extraActions, ?menuSlot()];
      case UpperNavBarVariant.sectionHeadPlain:
        leadingSlot = back();
        titleSlot = leading ?? titleText();
        actions = [...extraActions, ?menuSlot()];
    }

    final columnMode = FluffyThemes.isColumnMode(context);
    return _UpperNavBarParts(
      leading: leadingSlot,
      title: titleSlot,
      actions: actions,
      centerTitle: center,
      foreground: fg,
      titleStyle: titleStyle,
      toolbarHeight: columnMode ? columnModeHeight : height,
      // Column mode keeps the theme's 16pt action padding.
      actionsPadding: columnMode
          ? null
          : const EdgeInsetsDirectional.only(end: actionsEndPadding),
      titleSpacing:
          titleSpacing ??
          (variant == UpperNavBarVariant.search
              ? 10
              : leadingSlot != null
              ? 0
              : null),
      shape: showDivider
          ? Border(bottom: BorderSide(color: dividerColorFor(tokens)))
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _parts(context);
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: p.toolbarHeight,
      leading: p.leading,
      leadingWidth: UpperNavBar.leadingWidth,
      title: p.title,
      centerTitle: p.centerTitle,
      titleSpacing: p.titleSpacing,
      titleTextStyle: p.titleStyle,
      actions: p.actions,
      actionsPadding: p.actionsPadding,
      foregroundColor: p.foreground,
      iconTheme: IconThemeData(color: p.foreground),
      actionsIconTheme: IconThemeData(color: p.foreground),
      backgroundColor: backgroundColor,
      scrolledUnderElevation: 0,
      shape: p.shape,
      bottom: bottom,
    );
  }
}

class _UpperNavBarParts {
  final Widget? leading;
  final Widget? title;
  final List<Widget> actions;
  final bool centerTitle;
  final Color foreground;
  final TextStyle titleStyle;
  final double toolbarHeight;
  final EdgeInsetsGeometry? actionsPadding;
  final double? titleSpacing;
  final ShapeBorder? shape;

  const _UpperNavBarParts({
    required this.leading,
    required this.title,
    required this.actions,
    required this.centerTitle,
    required this.foreground,
    required this.titleStyle,
    required this.toolbarHeight,
    required this.actionsPadding,
    required this.titleSpacing,
    required this.shape,
  });
}

class _UpperNavBarSliver extends StatelessWidget {
  final UpperNavBar bar;
  final bool floating;
  final bool pinned;

  const _UpperNavBarSliver({
    required this.bar,
    required this.floating,
    required this.pinned,
  });

  @override
  Widget build(BuildContext context) {
    final p = bar._parts(context);
    return SliverAppBar(
      floating: floating,
      pinned: pinned,
      automaticallyImplyLeading: false,
      toolbarHeight: p.toolbarHeight,
      leading: p.leading,
      leadingWidth: UpperNavBar.leadingWidth,
      title: p.title,
      centerTitle: p.centerTitle,
      titleSpacing: p.titleSpacing,
      titleTextStyle: p.titleStyle,
      actions: p.actions,
      actionsPadding: p.actionsPadding,
      foregroundColor: p.foreground,
      iconTheme: IconThemeData(color: p.foreground),
      actionsIconTheme: IconThemeData(color: p.foreground),
      backgroundColor: bar.backgroundColor,
      scrolledUnderElevation: 0,
      shape: p.shape,
      bottom: bar.bottom,
    );
  }
}

/// A trailing action: a [UpperNavBar.actionIconSize] glyph centred in a
/// [UpperNavBar.actionSlotWidth] × bar-height tap target.
class _ActionSlot extends StatelessWidget {
  final VoidCallback onPressed;
  final TwIconData icon;
  final String tooltip;

  const _ActionSlot({
    required this.onPressed,
    required this.icon,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: UpperNavBar.actionSlotWidth,
    child: IconButton(
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      iconSize: UpperNavBar.actionIconSize,
      icon: TwIcon(icon, size: UpperNavBar.actionIconSize),
      tooltip: tooltip,
    ),
  );
}

/// `BackArrow` icon button. Defaults to [Navigator.maybePop], like
/// [BackButton]. No padding, so the 24px arrow keeps its size in the
/// [UpperNavBar.leadingWidth] slot.
class UpperNavBarBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const UpperNavBarBackButton({this.onPressed, super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const TwIcon(TwIcons.backArrow),
    padding: EdgeInsets.zero,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: onPressed ?? () => Navigator.maybePop(context),
  );
}
