import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/view_model/post_call_summary_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/call_screen_layout.dart';
import 'package:fluffychat/pages/dialer/widgets/caller_header.dart';
import 'package:fluffychat/pages/dialer/widgets/declined_banner.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/share_section.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

/// Dark-4 / Light-6: the ended call held on a summary after the other side
/// declined the info request. Dimmed caller, [DeclinedBanner], the
/// No action / Block choice (strangers with a call-to-connect request only)
/// and Done.
class PostCallSummary extends StatelessWidget {
  final CallerIdentity identity;
  final List<ShareableField> declinedFields;
  final PostCallSummaryViewModel Function() createViewModel;
  final String? country;
  final Uri? avatarUrl;
  final Client? client;

  const PostCallSummary({
    required this.identity,
    required this.declinedFields,
    required this.createViewModel,
    this.country,
    this.avatarUrl,
    this.client,
    super.key,
  });

  // Dark-4 metrics (y: banner 416, divider 486, card 554, Done 701). The
  // gap to the banner is tightened (design 53) because the plan-12 header
  // is ~24px taller than Dark-4's (96px avatar vs ~71px).
  static const double headerToBanner = 13;
  static const double bannerToDivider = 24;
  static const double dividerToTitle = 12;
  static const double titleToHint = 6;
  static const double hintToCard = 23;
  static const double cardToDone = 13;
  static const double cardWidth = 319;
  static const double doneWidth = 322;
  static const double textInset = 16;

  static double headerOpacityFor(Brightness brightness) =>
      brightness == Brightness.dark ? 0.3 : 0.85;

  static String errorMessage(Object? error, L10n l10n) => error is DioException
      ? TrustworkApiService.friendlyError(error)
      : l10n.oopsSomethingWentWrong;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return ViewModelBuilder<PostCallSummaryViewModel>(
      create: createViewModel,
      builder: (context, viewModel, _) {
        final state = viewModel.value;
        return CallScreenLayout(
          header: CallerHeader(
            identity: identity,
            status: CallerHeaderStatus.none,
            country: country,
            avatarUrl: avatarUrl,
            client: client,
            rejected: true,
            contentOpacity: headerOpacityFor(brightness),
          ),
          belowHeader: [
            Padding(
              padding: const EdgeInsets.only(top: headerToBanner),
              child: Column(
                children: [
                  DeclinedBanner(fields: declinedFields),
                  if (state.canBlock) ...[
                    const SizedBox(height: bannerToDivider),
                    _Choices(viewModel: viewModel),
                    const SizedBox(height: cardToDone),
                  ] else
                    const SizedBox(height: bannerToDivider),
                  SizedBox(
                    width: doneWidth,
                    child: BasicButton(
                      key: const Key('PostCallDone'),
                      label: L10n.of(context).done,
                      showIcon: state.busy,
                      icon: state.busy
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onPressed: state.busy
                          ? null
                          : () async {
                              final ok = await viewModel.done();
                              if (ok || !context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    errorMessage(
                                      viewModel.value.error,
                                      L10n.of(context),
                                    ),
                                  ),
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Choices extends StatelessWidget {
  final PostCallSummaryViewModel viewModel;

  const _Choices({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = viewModel.value;
    final blue = dark ? tokens.infoIconBlue : tokens.motifBlue;
    final divider = ShareSection.strokeFor(tokens, ShareSectionTone.info);

    Widget row({
      required PostCallChoice value,
      required Widget icon,
      required Widget title,
      Widget? subtitle,
    }) => RadioListTile<PostCallChoice>(
      key: Key('PostCall-${value.name}'),
      value: value,
      enabled: !state.busy,
      controlAffinity: ListTileControlAffinity.trailing,
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: VisualDensity.compact,
      horizontalTitleGap: 10,
      secondary: icon,
      title: title,
      subtitle: subtitle,
    );

    return SizedBox(
      width: DeclinedBanner.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(
            height: 1,
            thickness: 1,
            color: UpperNavBar.dividerColorFor(tokens),
          ),
          const SizedBox(height: PostCallSummary.dividerToTitle),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PostCallSummary.textInset,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.postCallWhatToDo,
                  style: tokens.btnNamesTxt.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.3,
                    color: dark ? tokens.infoIconBlue : tokens.onSurfaceStrong,
                  ),
                ),
                const SizedBox(height: PostCallSummary.titleToHint),
                Text(
                  l10n.postCallBlockHint,
                  style: tokens.btnNamesTxt.copyWith(
                    height: 1.55,
                    letterSpacing: 0.9,
                    color: tokens.onSurfaceStrong.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PostCallSummary.hintToCard),
          Center(
            // A Material (not a DecoratedBox) so the tiles' ink shows.
            child: Material(
              color: ShareSection.fillFor(tokens, ShareSectionTone.info),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: divider),
                borderRadius: BorderRadius.circular(tokens.radiusCard),
              ),
              child: Container(
                width: PostCallSummary.cardWidth,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
                child: RadioGroup<PostCallChoice>(
                  groupValue: state.choice,
                  onChanged: (choice) {
                    if (choice != null) viewModel.select(choice);
                  },
                  child: Column(
                    children: [
                      row(
                        value: PostCallChoice.noAction,
                        icon: TwIcon(TwIcons.trustworkShield, color: blue),
                        title: Text(
                          l10n.postCallNoAction,
                          style: tokens.btnNamesTxt.copyWith(
                            fontWeight: FontWeight.w700,
                            color: blue,
                          ),
                        ),
                        subtitle: Text(
                          l10n.postCallNoActionSubtitle,
                          style: tokens.btnNamesTxt.copyWith(color: blue),
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: divider),
                      row(
                        value: PostCallChoice.block,
                        icon: TwIcon(
                          TwIcons.handsetDecline,
                          color: tokens.decline,
                        ),
                        title: Text(
                          l10n.postCallBlock,
                          style: tokens.btnNamesTxt.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.decline,
                          ),
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: divider),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
