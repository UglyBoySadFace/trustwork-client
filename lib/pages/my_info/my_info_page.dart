import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/pages/settings/change_own_avatar.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

/// My Info tab (`/me`), Dark-6 built as the user's own profile (decision B2):
/// profile header, link to the sharing defaults and the sharing settings
/// (general and individual). Settings lives in the Chats tab's ⋮ menu.
class MyInfoPage extends StatelessWidget {
  /// Overrides the view model. For tests and goldens.
  final MyInfoViewModel Function()? createViewModel;

  /// Where the "Individual" sharing row leads.
  final String sharingPath;

  /// Back arrow in the bar: the page was opened from Settings > Account
  /// rather than as the My Info tab.
  final bool showBack;

  const MyInfoPage({
    super.key,
    this.sharingPath = '/me/sharing',
    this.showBack = false,
    @visibleForTesting this.createViewModel,
  });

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
          onBack: showBack ? () => context.pop() : null,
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
                      _SectionHeader(
                        text: l10n.sharingSettingsTitle,
                        tokens: tokens,
                      ),
                      _SharingSettingsRow(
                        key: const Key('MyInfoSharingGeneral'),
                        title: l10n.sharingGeneral,
                        subtitle: l10n.sharingGeneralDescription,
                        onTap: () => context.push('/settings/data-sharing'),
                      ),
                      _SharingSettingsRow(
                        key: const Key('MyInfoSharingIndividual'),
                        title: l10n.sharingIndividual,
                        subtitle: l10n.sharingIndividualDescription,
                        onTap: () => context.push(sharingPath),
                      ),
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
        onTap: () => unawaited(context.push('/settings/data-sharing')),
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

class _SectionHeader extends StatelessWidget {
  final String text;
  final TrustworkTokens tokens;

  const _SectionHeader({required this.text, required this.tokens});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: tokens.neutralLight.withValues(alpha: 0.5)),
      ),
    ),
    child: Text(
      text.toUpperCase(),
      textAlign: TextAlign.center,
      style: tokens.btnNamesTxt.copyWith(
        color: tokens.onSurfaceStrong,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
      ),
    ),
  );
}

/// "General" / "Individual" entry under SHARING SETTINGS.
class _SharingSettingsRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SharingSettingsRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: tokens.nameList.copyWith(
                      color: tokens.onSurfaceStrong,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: tokens.btnNamesTxt.copyWith(
                      color: tokens.neutralLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TwIcon(
              TwIcons.chevronRight,
              color: tokens.onSurfaceStrong,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}
