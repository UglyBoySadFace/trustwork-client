import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/pages/business_accounts/switch_business_account.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/navigation_rail.dart';
import 'package:fluffychat/widgets/trustwork/bottom_nav_new.dart';
import 'package:fluffychat/widgets/unread_rooms_badge.dart';

/// Phone shell around the three `StatefulShellRoute` branches: draws
/// [BottomNavNew] on the tab roots (`/rooms`, `/calls`, `/me`) and hides it
/// on pushed routes. Column mode never shows the bar; the rail carries the
/// tabs instead (see [withColumnRail]).
class TrustworkTabShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const TrustworkTabShell({required this.navigationShell, super.key});

  /// Branch index → tab. The Chats branch is first so `/rooms` stays the
  /// shell's default location.
  static const List<BottomTab> branchTabs = [
    BottomTab.chats,
    BottomTab.calls,
    BottomTab.myInfo,
  ];

  static const Map<BottomTab, String> tabRoots = {
    BottomTab.chats: '/rooms',
    BottomTab.calls: '/calls',
    BottomTab.myInfo: '/me',
  };

  static bool isTabRoot(String path) {
    final normalized = path.length > 1 && path.endsWith('/')
        ? path.substring(0, path.length - 1)
        : path;
    return tabRoots.containsValue(normalized);
  }

  /// Column mode: puts the rail (with Calls / My Info destinations) next to
  /// a tab page. Phones get [child] unchanged.
  static Widget withColumnRail(
    BuildContext context,
    BottomTab tab,
    Widget child,
  ) {
    if (!FluffyThemes.isColumnMode(context)) return child;
    return Row(
      children: [
        SpacesNavigationRail(
          activeSpaceId: null,
          activeTab: tab,
          onGoToChats: () => context.go('/rooms'),
          onGoToSpaceId: (spaceId) => context.go('/rooms?spaceId=$spaceId'),
        ),
        Container(color: Theme.of(context).dividerColor, width: 1),
        Expanded(child: child),
      ],
    );
  }

  /// Branch index of the Chats tab; the home tab that back returns to.
  static const int chatsBranch = 0;

  /// Whether system back may leave this shell (close the app) instead of
  /// being turned into a switch to Chats. Only a Calls / My Info tab root
  /// intercepts it; pushed pages (a deeper path) pop through their own
  /// navigator, and the Chats branch keeps the default behaviour (its own
  /// PopScopes, e.g. search mode, run first).
  static bool canPopShell({required int branchIndex, required String path}) =>
      branchIndex == chatsBranch || !isTabRoot(path);

  void _onSelect(BottomTab tab) {
    final index = branchTabs.indexOf(tab);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final routerDelegate = GoRouter.of(context).routerDelegate;
    return TrustworkBackground(
      child: ListenableBuilder(
        listenable: routerDelegate,
        builder: (context, _) {
          final showBar =
              !FluffyThemes.isColumnMode(context) &&
              isTabRoot(routerDelegate.currentConfiguration.uri.path);
          return PopScope(
            canPop: canPopShell(
              branchIndex: navigationShell.currentIndex,
              path: routerDelegate.currentConfiguration.uri.path,
            ),
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              navigationShell.goBranch(chatsBranch);
            },
            child: Scaffold(
              backgroundColor: Colors.transparent,
              // Not extended behind the bar: tab pages lay out (and float
              // their FABs) above it.
              body: navigationShell,
              bottomNavigationBar: showBar
                  ? Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Only while acting for a business account.
                          const BusinessActiveBanner(),
                          _ChatsBadgeBuilder(
                            builder: (context, unread) => BottomNavNew(
                              current: branchTabs[navigationShell.currentIndex],
                              chatsBadge: unread,
                              onSelect: _onSelect,
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// Rebuilds with the rail's Chats unread count (`navigation_rail.dart`).
class _ChatsBadgeBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, int unread) builder;

  const _ChatsBadgeBuilder({required this.builder});

  @override
  Widget build(BuildContext context) {
    final client = Matrix.of(context).client;
    return StreamBuilder(
      key: ValueKey(client.userID.toString()),
      stream: client.onSync.stream
          .where((s) => s.hasRoomUpdate)
          .rateLimit(const Duration(seconds: 1)),
      builder: (context, _) => builder(
        context,
        UnreadRoomsBadge.countFor(client, (Room room) => true),
      ),
    );
  }
}
