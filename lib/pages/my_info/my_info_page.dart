import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_widgets.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/pages/settings/change_own_avatar.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/set_own_status.dart';
import 'package:fluffychat/utils/show_work_in_progress.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/qr_code_viewer.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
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
                trustworkPhone: matrix.trustworkPhone,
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
                                leadingAction: _HeaderAction(
                                  key: const Key('MyInfoReverify'),
                                  label: l10n.reverify,
                                  onTap: () => showWorkInProgress(context),
                                ),
                                trailingAction: _HeaderAction(
                                  key: const Key('MyInfoEditPhoto'),
                                  label: l10n.editPhoto,
                                  onTap: onAvatarTap,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: horizontalInset,
                  ),
                  sliver: SliverList.list(
                    children: [
                      _SectionHeader(text: l10n.aboutMe, tokens: tokens),
                      _AboutRow(
                        key: const Key('MyInfoAboutName'),
                        title: l10n.name,
                        value: state.displayName,
                      ),
                      _AboutRow(
                        key: const Key('MyInfoAboutNumber'),
                        title: l10n.trustworkNumber,
                        value: formatTrustworkId(state.mxid),
                        actions: [
                          _RowAction(
                            icon: Icons.copy_outlined,
                            tooltip: l10n.copyToClipboard,
                            onTap: () => _copyNumber(context, state.mxid),
                          ),
                          _RowAction(
                            icon: Icons.qr_code_2_outlined,
                            tooltip: l10n.showQrCode,
                            onTap: () => showQrCodeViewer(context, state.mxid),
                          ),
                        ],
                      ),
                      _AboutRow(
                        key: const Key('MyInfoExtraIds'),
                        title: l10n.extraIdRowTitle,
                        value: l10n.extraIdRowSubtitle,
                        onTap: () => context.push(extraIdsPath),
                        actions: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: TwIcon(
                              TwIcons.chevronRight,
                              color: tokens.onSurfaceStrong,
                              size: 14,
                            ),
                          ),
                        ],
                      ),
                      _AboutRow(
                        key: const Key('MyInfoAboutCountry'),
                        title: l10n.countryLabel,
                        // TODO(design-B3): real country once `GET /me` has
                        // it, as in [ContactSettings].
                        value: l10n.countryPlaceholderCzechRepublic,
                      ),
                      _AboutRow(
                        key: const Key('MyInfoAboutStatus'),
                        title: l10n.status,
                        value: state.statusMessage?.isNotEmpty == true
                            ? state.statusMessage!
                            : l10n.noStatusSet,
                        onEdit: () => setOwnStatus(context),
                      ),
                      _AboutRow(
                        key: const Key('MyInfoAboutAddress'),
                        title: l10n.myAddress,
                        // The middleware doesn't hand out the own address yet.
                        value: l10n.notAvailableYet,
                        onTap: () => showWorkInProgress(context),
                      ),
                      _AboutRow(
                        key: const Key('MyInfoAboutPhone'),
                        title: l10n.connectedPhoneNumber,
                        value: state.phone ?? l10n.notAvailableYet,
                        onEdit: () => showWorkInProgress(context),
                      ),
                      const SizedBox(height: 24),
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
                      fontSize: 16,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: tokens.btnNamesTxt.copyWith(
                      color: tokens.neutralLight,
                      fontSize: 13,
                      letterSpacing: 0,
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

void _copyNumber(BuildContext context, String mxid) async {
  await Clipboard.setData(ClipboardData(text: formatTrustworkId(mxid)));
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(L10n.of(context).copiedToClipboard)));
}

/// "Reverify" / "Edit photo" text button beside the avatar.
class _HeaderAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HeaderAction({required this.label, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tokens.motifBlue,
        ),
      ),
    );
  }
}

/// One ABOUT ME entry: a bold title (with a pencil when [onEdit] is set)
/// over its value, and optional icon actions on the right.
class _AboutRow extends StatelessWidget {
  final String title;
  final String value;
  final VoidCallback? onEdit;
  final VoidCallback? onTap;
  final List<Widget> actions;

  const _AboutRow({
    required this.title,
    required this.value,
    this.onEdit,
    this.onTap,
    this.actions = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final edit = onEdit;
    return InkWell(
      onTap: onTap ?? edit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: tokens.onSurfaceStrong,
                          ),
                        ),
                      ),
                      if (edit != null) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: tokens.onSurfaceStrong,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    key: const Key('MyInfoAboutValue'),
                    style: TextStyle(fontSize: 14, color: tokens.neutralLight),
                  ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

class _RowAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RowAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    icon: Icon(icon, color: TrustworkTokens.of(context).onSurfaceStrong),
  );
}
