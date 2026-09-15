import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/pages/settings/change_own_avatar.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/action_type_shortinfo_combo.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

/// My Info tab (`/me`), Dark-6 built as the user's own profile (decision B2):
/// profile header, link to the sharing defaults, recents, and the Settings
/// entry.
class MyInfoPage extends StatelessWidget {
  /// Overrides the view model. For tests and goldens.
  final MyInfoViewModel Function()? createViewModel;

  const MyInfoPage({super.key, @visibleForTesting this.createViewModel});

  /// Header height when expanded (Dark-6: name top to ID underline).
  static const double headerExpandedHeight = 310;
  static const double headerTopPadding = 25;
  static const double horizontalInset = 24;
  static const double linkWidth = 284;
  static const double linkHeight = 31;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.sectionHeadPlain,
          title: l10n.myInfoTitle,
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: ViewModelBuilder<MyInfoViewModel>(
          create:
              createViewModel ??
              () => MyInfoViewModel(
                client: matrix.client,
                callHistory: CallHistoryService.forClient(matrix.client),
                trustworkDisplayName: matrix.trustworkDisplayName,
              ),
          builder: (context, viewModel, _) {
            final state = viewModel.value;
            Future<void> onAvatarTap() async {
              final changed = await changeOwnAvatar(
                context,
                hasAvatar: state.avatarUrl != null,
              );
              if (changed) await viewModel.loadProfile();
            }

            return CustomScrollView(
              key: const Key('MyInfoScrollView'),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                  elevation: 0,
                  toolbarHeight: ContactSettings.collapsedHeight,
                  collapsedHeight: ContactSettings.collapsedHeight,
                  expandedHeight: headerExpandedHeight,
                  flexibleSpace: LayoutBuilder(
                    builder: (context, constraints) {
                      final collapsed =
                          constraints.maxHeight < headerExpandedHeight * 0.6;
                      if (collapsed) {
                        return ColoredBox(
                          color: TopFade.colorFor(tokens),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: horizontalInset + 15,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ContactSettings(
                                variant: ContactSettingsVariant.collapsed,
                                mxid: state.mxid,
                                name: state.displayName,
                                avatarUrl: state.avatarUrl,
                                client: viewModel.client,
                                onAvatarTap: onAvatarTap,
                              ),
                            ),
                          ),
                        );
                      }
                      return ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          minHeight: headerExpandedHeight,
                          maxHeight: headerExpandedHeight,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              top: headerTopPadding,
                              left: horizontalInset,
                              right: horizontalInset,
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: ContactSettings(
                                mxid: state.mxid,
                                name: state.displayName,
                                status: state.statusMessage,
                                avatarUrl: state.avatarUrl,
                                client: viewModel.client,
                                onAvatarTap: onAvatarTap,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Own shared-data preview: no ADDRESS / AGE value rows (B3),
                // so their space is closed up; only the sharing-defaults link.
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
                SliverToBoxAdapter(
                  child: Center(child: _SeeWhatYouShareLink(tokens: tokens)),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 51)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: horizontalInset,
                  ),
                  sliver: SliverList.list(
                    children: [
                      _RecentsHeader(tokens: tokens),
                      if (state.recents.isEmpty)
                        Padding(
                          key: const Key('MyInfoRecentsEmpty'),
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            l10n.recentsEmpty,
                            textAlign: TextAlign.center,
                            style: tokens.nameList.copyWith(
                              color: tokens.neutralLight,
                            ),
                          ),
                        ),
                      ValueListenableBuilder(
                        valueListenable: ContactRequestEventIndex.revision,
                        builder: (context, _, _) => Column(
                          children: [
                            for (final recent in state.recents)
                              _RecentRow(recent: recent),
                          ],
                        ),
                      ),
                      _SettingsRow(tokens: tokens),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SeeWhatYouShareLink extends StatelessWidget {
  final TrustworkTokens tokens;

  const _SeeWhatYouShareLink({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final fg = tokens.onSurfaceStrong;
    final radius = BorderRadius.circular(tokens.radiusCard);
    return Material(
      color: tokens.infoWindow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tokens.infoCall.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        key: const Key('MyInfoSeeWhatYouShare'),
        borderRadius: radius,
        onTap: () => context.go('/rooms/settings/data-sharing'),
        child: SizedBox(
          width: MyInfoPage.linkWidth,
          height: MyInfoPage.linkHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const TwBadge(size: 13),
                const SizedBox(width: 18),
                Flexible(
                  child: Text(
                    L10n.of(context).seeWhatYouShare,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.nameList.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                TwIcon(TwIcons.chevronRight, color: fg, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentsHeader extends StatelessWidget {
  final TrustworkTokens tokens;

  const _RecentsHeader({required this.tokens});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: tokens.neutralLight.withValues(alpha: 0.5)),
      ),
    ),
    child: Text(
      L10n.of(context).recents.toUpperCase(),
      textAlign: TextAlign.center,
      style: tokens.btnNamesTxt.copyWith(
        color: tokens.onSurfaceStrong,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
      ),
    ),
  );
}

class _RecentRow extends StatelessWidget {
  final MyInfoRecent recent;

  const _RecentRow({required this.recent});

  static String labelFor(RecentActionType type, L10n l10n) => switch (type) {
    RecentActionType.directMessage => l10n.actionDirectMessage,
    RecentActionType.groupChat => l10n.actionGroupChat,
    RecentActionType.missedCall => l10n.callMissed,
    RecentActionType.outgoingCall => l10n.callOutgoing,
    RecentActionType.incomingCall => l10n.callIncoming,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final room = matrix.client.getRoomById(recent.roomId);
    if (room != null) ContactRequestEventIndex.ensureScanned(room);
    // Pending incoming request (C3 (a)): no name, no picture, no message
    // content.
    final unknown =
        room != null &&
        pendingIncomingContactRequest(room, matrix.contactsCache) != null;
    final title = room == null || unknown
        ? null
        : contactRequestRoomTitle(room, matrix.contactsCache, l10n);
    final event = recent.event;
    final String preview;
    if (unknown) {
      preview = l10n.contactRequestListPreview;
    } else if (event != null) {
      preview = event.calcLocalizedBodyFallback(
        MatrixLocals(l10n),
        hideReply: true,
        hideEdit: true,
        plaintextBody: true,
        removeMarkdown: true,
      );
    } else {
      preview = title ?? '';
    }

    return ActionTypeShortinfoCombo(
      key: ValueKey(
        'MyInfoRecent-${recent.roomId}-${recent.time.millisecondsSinceEpoch}',
      ),
      avatar: Avatar(
        mxContent: unknown ? null : room?.avatar,
        name: title,
        size: AvatarSize.list.dimension,
        client: matrix.client,
        identity: unknown ? AvatarIdentity.unknown : AvatarIdentity.known,
        unknownStyle: AvatarUnknownStyle.ringed,
      ),
      actionType: labelFor(recent.actionType, l10n),
      preview: preview,
      timeLabel: recent.time.localizedTimeShort(context),
      onTap: () => context.go('/rooms/${recent.roomId}'),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final TrustworkTokens tokens;

  const _SettingsRow({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final fg = UpperNavBar.foregroundFor(tokens, Theme.of(context).brightness);
    return InkWell(
      key: const Key('MyInfoSettingsTile'),
      onTap: () => unawaited(Future(() => context.go('/rooms/settings'))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 8, 10, 8),
          child: Row(
            children: [
              TwIcon(TwIcons.settings, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  L10n.of(context).settings,
                  style: tokens.nameList.copyWith(color: fg),
                ),
              ),
              TwIcon(TwIcons.chevronRight, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
