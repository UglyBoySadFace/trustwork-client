import 'package:flutter/material.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_state.dart';
import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_view_model.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/data_sharing/sharing_levels.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/share_section.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// Global sharing defaults (Dark-5, decision B1): "What you share with them",
/// one ADDRESS and one AGE level (the switches are exclusive), a "They see"
/// summary per group and an explicit save. With a [contactName] the same
/// screen edits that contact's individual levels.
class SettingsDataSharingView extends StatefulWidget {
  final SettingsDataSharingViewModel viewModel;

  /// Set when editing one contact's individual levels.
  final String? contactName;

  const SettingsDataSharingView(this.viewModel, {this.contactName, super.key});

  /// Text inset (Dark-5: texts at x 24, cards at x 15).
  static const double textInset = 24;
  static const double sectionInset = 15;

  @override
  State<SettingsDataSharingView> createState() =>
      _SettingsDataSharingViewState();
}

class _SettingsDataSharingViewState extends State<SettingsDataSharingView> {
  String? _lastSaveError;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    final error = widget.viewModel.value.saveError;
    if (error != null && error != _lastSaveError) {
      _lastSaveError = error;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(SnackBar(content: Text(error)));
    } else if (error == null) {
      _lastSaveError = null;
    }
  }

  Future<void> _confirmLeave() async {
    final l10n = L10n.of(context);
    final result = await showOkCancelAlertDialog(
      context: context,
      title: l10n.discardSharingChangesTitle,
      message: l10n.discardSharingChangesMessage,
      okLabel: l10n.discardChanges,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (result != OkCancelResult.ok || !mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.viewModel.value;
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);

    return PopScope(
      canPop: !state.dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: TrustworkBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: UpperNavBar(
            variant: UpperNavBarVariant.sectionHead,
            title: widget.contactName ?? l10n.sharingSettingsTitle,
            onBack: FluffyThemes.isColumnMode(context)
                ? null
                : () => Navigator.of(context).maybePop(),
            backgroundColor: TopFade.colorFor(tokens),
          ),
          body: MaxWidthBody(child: _buildBody(context, tokens, state, l10n)),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TrustworkTokens tokens,
    SettingsDataSharingState state,
    L10n l10n,
  ) {
    if (state.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              state.loadError!,
              textAlign: TextAlign.center,
              style: tokens.nameList.copyWith(color: tokens.onSurfaceStrong),
            ),
            const SizedBox(height: 16),
            BasicButton(
              label: l10n.tryAgain,
              icon: const Icon(Icons.refresh),
              onPressed: widget.viewModel.retry,
            ),
          ],
        ),
      );
    }

    final vm = widget.viewModel;
    final busy = state.saving;
    final caps = tokens.btnNamesTxt.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    );

    final addressEntries = ShareSection.entriesFor(
      ShareableCategory.address,
      l10n,
      isOn: (f) => AddressLevel.forField(f) == state.address,
      onChanged: vm.toggleAddress,
      busy: busy,
    );
    final ageEntries = [
      ShareSectionEntry(
        label: l10n.ageDontShare,
        on: state.age == AgeLevel.none,
        busy: busy,
        onChanged: (on) => vm.toggleAge(null, on),
      ),
      ...ShareSection.entriesFor(
        ShareableCategory.age,
        l10n,
        isOn: (f) => AgeLevel.forField(f) == state.age,
        onChanged: vm.toggleAge,
        busy: busy,
      ),
    ];

    const textPadding = EdgeInsets.symmetric(
      horizontal: SettingsDataSharingView.textInset,
    );
    const sectionPadding = EdgeInsets.symmetric(
      horizontal: SettingsDataSharingView.sectionInset,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: textPadding,
          child: Text(
            l10n.whatYouShareWithThem.toUpperCase(),
            style: caps.copyWith(color: tokens.infoIconBlue),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: textPadding,
          child: Text(
            l10n.sharingLevelsExplanation,
            style: tokens.btnNamesTxt.copyWith(
              color: tokens.onSurfaceStrong.withValues(alpha: 0.8),
              letterSpacing: 1.2,
              height: 1.6,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: sectionPadding,
          child: ShareSection(
            key: const Key('SharingDefaultsAddress'),
            category: ShareableCategory.address,
            entries: addressEntries,
            footer: _TheySee(
              text: l10n.theySee(_addressSummary(state.address, l10n)),
              style: caps,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: sectionPadding,
          child: ShareSection(
            key: const Key('SharingDefaultsAge'),
            category: ShareableCategory.age,
            entries: ageEntries,
            footer: _TheySee(
              text: l10n.theySee(_ageSummary(state.age, l10n)),
              style: caps,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: _InfoNote(
            text: widget.contactName == null
                ? l10n.defaultsLiveInMyInfo
                : l10n.individualSharingNote(widget.contactName!),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            width: double.infinity,
            child: BasicButton(
              key: const Key('SharingDefaultsSave'),
              label: l10n.saveChanges,
              showIcon: busy,
              icon: busy
                  ? SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator.adaptive(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(tokens.white),
                      ),
                    )
                  : null,
              onPressed: state.dirty && !busy ? vm.save : null,
            ),
          ),
        ),
        if (widget.contactName != null && state.isOverride) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              key: const Key('SharingIndividualReset'),
              onPressed: busy ? null : vm.resetToGeneral,
              child: Text(
                l10n.useGeneralSharingSettings,
                style: tokens.nameList.copyWith(color: tokens.infoIconBlue),
              ),
            ),
          ),
        ],
        const SizedBox(height: 32),
      ],
    );
  }

  static String _addressSummary(AddressLevel level, L10n l10n) =>
      switch (level) {
        AddressLevel.country => l10n.sharingSummaryCountry,
        AddressLevel.region => l10n.sharingSummaryRegion,
        AddressLevel.street => l10n.sharingSummaryStreet,
        AddressLevel.streetFull => l10n.sharingSummaryStreetFull,
      };

  static String _ageSummary(AgeLevel level, L10n l10n) => switch (level) {
    AgeLevel.none => l10n.sharingSummaryAgeNone,
    AgeLevel.isAdult => l10n.sharingSummaryIsAdult,
    AgeLevel.decadeOfAge => l10n.sharingSummaryDecade,
    AgeLevel.fullAge => l10n.sharingSummaryFullAge,
  };
}

/// "They see: …" footer under a share section.
class _TheySee extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _TheySee({required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.infoCall,
              shape: BoxShape.circle,
            ),
            child: TwIcon(TwIcons.shieldCheck, color: tokens.white, size: 13),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: style.copyWith(color: tokens.onSurfaceStrong),
            ),
          ),
        ],
      ),
    );
  }
}

/// Info card with an `information-circle` glyph.
class _InfoNote extends StatelessWidget {
  final String text;

  const _InfoNote({required this.text});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ShareSection.fillFor(tokens, ShareSectionTone.info),
        border: Border.all(
          color: ShareSection.strokeFor(tokens, ShareSectionTone.info),
        ),
        borderRadius: BorderRadius.circular(tokens.radiusCard),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
        child: Row(
          children: [
            TwIcon(
              TwIcons.informationCircle,
              color: tokens.neutralLight,
              size: 20,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                text,
                style: tokens.nameList.copyWith(
                  color: tokens.onSurfaceStrong.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
