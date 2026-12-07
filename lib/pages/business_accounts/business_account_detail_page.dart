import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/show_work_in_progress.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_modal_action_popup.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_text_input_dialog.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'business_widgets.dart';

/// "Business account detail" (Figma `Detail - v1 Regular User`, `Detail - v2
/// Admin`) and, while the account is not approved, the application under
/// review (`v01 creation`, second frame).
class BusinessAccountDetailPage extends StatefulWidget {
  final int accountId;

  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  const BusinessAccountDetailPage({
    required this.accountId,
    this.service,
    super.key,
  });

  @override
  State<BusinessAccountDetailPage> createState() =>
      _BusinessAccountDetailPageState();
}

class _BusinessAccountDetailPageState extends State<BusinessAccountDetailPage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await _service.refresh();
      if (!mounted) return;
      // Gone (cancelled, left, removed): nothing to show here any more.
      if (_service.findById(widget.accountId) == null) _leavePage();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = businessErrorText(e, L10n.of(context)));
    }
  }

  void _leavePage() =>
      context.canPop() ? context.pop() : context.go(businessAccountsPath);

  /// Runs [action] with the buttons disabled; reports a failure.
  Future<bool> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) showBusinessError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String okLabel,
    String? cancelLabel,
  }) async {
    final result = await showMessageBox(
      context: context,
      title: title,
      message: message,
      okLabel: okLabel,
      cancelLabel: cancelLabel ?? L10n.of(context).cancel,
    );
    return result == OkCancelResult.ok && mounted;
  }

  Future<void> _toggleActive(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final activating = account.isActive != true;
    final done = await _run(
      () => activating ? _service.activate(account.id) : _service.deactivate(),
    );
    if (!done) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            activating
                ? l10n.businessSwitchedTo(account.name)
                : l10n.businessSwitchedToPersonal,
          ),
        ),
      );
  }

  Future<void> _editName(BusinessAccount account) async {
    final l10n = L10n.of(context);
    // A staged change is what the admin last asked for: edit that.
    final current = account.pendingChanges?.name ?? account.name;
    final input = await showTextInputDialog(
      context: context,
      title: l10n.businessEditNameTitle,
      hintText: l10n.businessNameHint,
      initialText: current,
      okLabel: l10n.ok,
      cancelLabel: l10n.cancel,
      maxLength: businessTextMaxLength,
      validator: (text) => text.trim().isEmpty ? l10n.businessNameHint : null,
    );
    if (input == null || !mounted || input.trim() == current) return;
    await _update(account, name: input.trim());
  }

  Future<void> _editDescription(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final input = await showTextInputDialog(
      context: context,
      title: l10n.businessEditClaimTitle,
      hintText: l10n.businessClaimHint,
      initialText: account.pendingChanges != null
          ? account.pendingChanges!.description
          : account.description,
      okLabel: l10n.ok,
      cancelLabel: l10n.cancel,
      maxLength: businessTextMaxLength,
      minLines: 1,
      maxLines: 4,
    );
    if (input == null || !mounted) return;
    // An empty string clears the claim server-side.
    await _update(account, description: input.trim());
  }

  Future<void> _editLogo(BusinessAccount account) async {
    final pending = account.pendingChanges;
    final current = pending != null ? pending.logoUrl : account.logoUrl;
    final change = await changeBusinessLogo(context, hasLogo: current != null);
    if (change == null || !mounted) return;
    change.removed
        ? await _update(account, removeLogo: true)
        : await _update(account, logoUrl: change.logoUrl);
  }

  /// The admin's single "Edit" (Figma `Detail - v2 Admin`, 1585:25905).
  ///
  /// HOOK for the edit screen (Figma 1726:4435), which is built next: swap
  /// the body of this method for `context.push(...)` to that screen. Until
  /// then it offers the existing per-field dialogs.
  Future<void> _openEdit(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final field = await showModalActionPopup<_EditField>(
      context: context,
      title: l10n.businessEditInfo,
      cancelLabel: l10n.cancel,
      actions: [
        AdaptiveModalAction(
          label: l10n.businessNameLabel,
          value: _EditField.name,
          icon: const Icon(Icons.badge_outlined),
        ),
        AdaptiveModalAction(
          label: l10n.businessClaimLabel,
          value: _EditField.claim,
          icon: const Icon(Icons.short_text),
        ),
        AdaptiveModalAction(
          label: l10n.businessCompanyLogo,
          value: _EditField.logo,
          icon: const Icon(Icons.image_outlined),
        ),
      ],
    );
    if (field == null || !mounted) return;
    switch (field) {
      case _EditField.name:
        await _editName(account);
      case _EditField.claim:
        await _editDescription(account);
      case _EditField.logo:
        await _editLogo(account);
    }
  }

  /// "Transfer admin privileges" is not built yet (Figma 1617:4367 is its
  /// work-in-progress notice).
  Future<void> _transferAdmin() async {
    final l10n = L10n.of(context);
    await showMessageBoxOk(
      context: context,
      title: l10n.businessTransferAdmin,
      message: l10n.featureInFullVersion,
    );
  }

  Future<void> _update(
    BusinessAccount account, {
    String? name,
    String? description,
    String? logoUrl,
    bool removeLogo = false,
  }) async {
    final l10n = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    BusinessAccount? updated;
    final done = await _run(() async {
      updated = await TrustworkApiService.instance.updateBusinessAccount(
        account.id,
        name: name,
        description: description,
        logoUrl: logoUrl,
        removeLogo: removeLogo,
      );
      await _service.refresh();
    });
    // An approved account's edit is only staged: say so, because the page
    // keeps showing the approved values.
    if (done && updated?.pendingChanges != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.businessChangesSentForReview)),
        );
    }
  }

  /// Has the review link sent to Trustwork again (stuck application or
  /// staged change). The server allows it once per 10 minutes.
  Future<void> _resendReview(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = await _run(
      () =>
          TrustworkApiService.instance.resendBusinessReviewRequest(account.id),
    );
    if (!done) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.businessReviewResent)));
  }

  Future<void> _leave(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final confirmed = await _confirm(
      title: l10n.businessLeave,
      message: l10n.businessLeaveMessage(account.name),
      okLabel: l10n.businessLeaveYes,
    );
    if (!confirmed) return;
    final done = await _run(() async {
      await TrustworkApiService.instance.leaveBusinessAccount(account.id);
      await _service.refresh();
    });
    if (done && mounted) _leavePage();
  }

  /// Cancels the application (not approved yet) or the whole account.
  Future<void> _delete(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final approved = account.status == BusinessAccountsService.statusApproved;
    final confirmed = approved
        ? await _confirm(
            title: l10n.businessCancelAccount,
            message: l10n.businessCancelAccountMessage(account.name),
            okLabel: l10n.businessCancelAccountYes,
          )
        : await _confirm(
            title: l10n.businessCancelApplicationTitle,
            message: l10n.businessCancelApplicationMessage(account.name),
            okLabel: l10n.businessCancelApplicationYes,
            cancelLabel: l10n.businessCancelApplicationNo,
          );
    if (!confirmed) return;
    final done = await _run(() async {
      await TrustworkApiService.instance.deleteBusinessAccount(account.id);
      await _service.refresh();
    });
    if (done && mounted) _leavePage();
  }

  Future<void> _answerInvitation(
    BusinessAccount account, {
    required bool accept,
  }) async {
    final l10n = L10n.of(context);
    if (!accept) {
      final confirmed = await _confirm(
        title: l10n.businessDeclineTitle,
        message: l10n.businessDeclineMessage(account.name),
        okLabel: l10n.ok,
      );
      if (!confirmed) return;
    }
    final done = await _run(() async {
      final api = TrustworkApiService.instance;
      accept
          ? await api.joinBusinessAccount(account.id)
          : await api.declineBusinessAccount(account.id);
      await _service.refresh();
    });
    if (done && !accept && mounted) _leavePage();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ValueListenableBuilder(
      valueListenable: _service.accounts,
      builder: (context, _, _) {
        final account = _service.findById(widget.accountId);
        final approved =
            account?.status == BusinessAccountsService.statusApproved;
        return BusinessScaffold(
          title: account == null || approved
              ? l10n.businessDetailTitle
              : l10n.linkedBusinessAccounts,
          child: account == null
              ? BusinessLoadState(error: _error, onRetry: _load)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._body(context, account),
                    const SizedBox(height: 32),
                  ],
                ),
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, BusinessAccount account) {
    if (account.myStatus == BusinessAccountsService.memberInvited) {
      return [const SizedBox(height: 16), ..._invitation(context, account)];
    }
    if (account.status != BusinessAccountsService.statusApproved) {
      return [const SizedBox(height: 16), ..._application(context, account)];
    }
    return BusinessAccountsService.isAdmin(account)
        ? _admin(context, account)
        : _regular(context, account);
  }

  Widget _switchButton(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    return Center(
      child: BasicButton(
        key: const Key('BusinessSwitchButton'),
        label: account.isActive == true
            ? l10n.businessSwitchToPersonal
            : l10n.businessSwitchTo,
        icon: const TwIcon(TwIcons.switchUser, size: 23),
        iconGap: 8,
        horizontalPadding: 18,
        onPressed: _busy ? null : () => _toggleActive(account),
      ),
    );
  }

  List<Widget> _invitation(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    return [
      BusinessIdentityRow(
        name: account.name,
        subtitle: l10n.businessInvitedToJoin,
        logoUrl: account.logoUrl,
      ),
      if (account.description?.isNotEmpty ?? false)
        BusinessClaim(description: account.description),
      const SizedBox(height: 24),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          BusinessAcceptButton(
            label: l10n.accept,
            onPressed: _busy
                ? null
                : () => _answerInvitation(account, accept: true),
          ),
          BusinessDestructiveButton(
            label: l10n.decline,
            onPressed: _busy
                ? null
                : () => _answerInvitation(account, accept: false),
          ),
        ],
      ),
    ];
  }

  /// Submitted, not approved: read-only with the review notice.
  List<Widget> _application(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final rejected = account.status == BusinessAccountsService.statusRejected;
    return [
      BusinessIdentityRow(name: account.name, logoUrl: account.logoUrl),
      BusinessClaim(description: account.description),
      const SizedBox(height: 24),
      Text(
        rejected ? l10n.businessRejectedNotice : l10n.businessBeingReviewed,
        key: const Key('BusinessReviewNotice'),
        textAlign: TextAlign.center,
        style: tokens.btnNamesTxt.copyWith(
          color: rejected ? tokens.decline : tokens.onSurfaceStrong,
          fontSize: 13,
          letterSpacing: 0.9,
        ),
      ),
      const SizedBox(height: 20),
      if (BusinessAccountsService.isAdmin(account)) ...[
        if (!rejected)
          Center(
            child: BusinessTextAction(
              key: const Key('BusinessResendReview'),
              label: l10n.businessResendReview,
              icon: Icons.refresh,
              onPressed: _busy ? null : () => _resendReview(account),
            ),
          ),
        const SizedBox(height: 8),
        Center(
          child: BusinessDestructiveButton(
            key: const Key('BusinessCancelApplication'),
            label: l10n.businessCancelApplication,
            onPressed: _busy ? null : () => _delete(account),
          ),
        ),
      ],
    ];
  }

  /// What the admin changed on an approved account and Trustwork has not
  /// reviewed yet. The rows above keep showing the approved values.
  Widget _pendingChanges(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final pending = account.pendingChanges!;
    final lines = [
      if (pending.name != account.name) l10n.businessPendingName(pending.name),
      if ((pending.description ?? '') != (account.description ?? ''))
        (pending.description ?? '').isEmpty
            ? l10n.businessPendingClaimRemoved
            : l10n.businessPendingClaim(pending.description!),
      if (pending.logoUrl != account.logoUrl)
        pending.logoUrl == null
            ? l10n.businessPendingLogoRemoved
            : l10n.businessPendingLogoNew,
    ];
    final body = tokens.btnNamesTxt.copyWith(
      color: tokens.onSurfaceStrong,
      fontSize: 13,
      letterSpacing: 0,
    );
    return Container(
      key: const Key('BusinessPendingChanges'),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BusinessLogo.tileColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.businessChangesPendingTitle,
            style: body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          for (final line in lines) Text(line, style: body),
          const SizedBox(height: 4),
          Text(l10n.businessChangesPendingBody, style: body),
          BusinessTextAction(
            key: const Key('BusinessResendReview'),
            label: l10n.businessResendReview,
            icon: Icons.refresh,
            onPressed: _busy ? null : () => _resendReview(account),
          ),
        ],
      ),
    );
  }

  /// The communication lists need what the server can't see (E2EE): only
  /// the section head and the work-in-progress line for now.
  Widget _communicationPlaceholder(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Padding(
      key: const Key('BusinessCommunicationWip'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        L10n.of(context).featureInFullVersion,
        textAlign: TextAlign.center,
        style: tokens.btnNamesTxt.copyWith(
          color: ContactListRow.secondaryColorFor(tokens),
          fontSize: ContactListRow.previewFontSize,
          height: 1.3,
          letterSpacing: 0,
        ),
      ),
    );
  }

  List<Widget> _regular(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    return [
      const SizedBox(height: 22),
      BusinessIdentityRow(
        name: account.name,
        subtitle: businessRoleLine(l10n, account),
        logoUrl: account.logoUrl,
      ),
      const SizedBox(height: 14),
      _switchButton(context, account),
      const SizedBox(height: 9),
      Center(
        child: BusinessDestructiveLink(
          key: const Key('BusinessLeaveLink'),
          label: l10n.businessLeave,
          onPressed: _busy ? null : () => _leave(account),
        ),
      ),
      const SizedBox(height: 18),
      BusinessSectionHeader(l10n.businessRecentCommunication),
      _communicationPlaceholder(context),
    ];
  }

  List<Widget> _admin(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    final peoplePath = '$businessAccountsPath/${account.id}/people';
    return [
      const SizedBox(height: 19),
      _switchButton(context, account),
      const SizedBox(height: 23),
      BusinessSectionHeader(l10n.businessEditInfo),
      const SizedBox(height: 0),
      BusinessIdentityRow(
        name: account.name,
        subtitle: businessRoleLine(l10n, account),
        logoUrl: account.logoUrl,
      ),
      const SizedBox(height: 5),
      BusinessClaim(description: account.description),
      if (account.pendingChanges != null) _pendingChanges(context, account),
      const SizedBox(height: 24),
      Center(
        child: BasicButton(
          key: const Key('BusinessEditButton'),
          label: l10n.edit,
          icon: const Icon(Icons.edit_outlined, size: 27),
          iconGap: 5,
          horizontalPadding: 25,
          onPressed: _busy ? null : () => _openEdit(account),
        ),
      ),
      const SizedBox(height: 22),
      BusinessSectionHeader(l10n.businessPeopleAndComms),
      const SizedBox(height: 8),
      BusinessMenuRow(
        key: const Key('BusinessPeopleRow'),
        title: l10n.businessPeopleInAccount(account.memberCount ?? 0),
        onTap: () => context.push(peoplePath),
        trailing: BusinessTextAction(
          key: const Key('BusinessAddNew'),
          label: l10n.businessAddNew,
          icon: Icons.add_circle_outline,
          iconSize: 16,
          onPressed: () => context.push('$peoplePath/add'),
        ),
      ),
      const SizedBox(height: 2),
      BusinessMenuRow(
        title: l10n.businessCommunications,
        onTap: () => showWorkInProgress(context),
      ),
      const SizedBox(height: 20),
      BusinessSectionHeader(l10n.businessManageAccount),
      const SizedBox(height: 8),
      BusinessMenuRow(title: l10n.businessTransferAdmin, onTap: _transferAdmin),
      const SizedBox(height: 2),
      // Last on purpose: the irreversible action sits at the very bottom.
      // White like its neighbours, as in the design; the confirmation says
      // what it does.
      BusinessMenuRow(
        key: const Key('BusinessCancelAccountRow'),
        title: l10n.businessCancelAccount,
        onTap: _busy ? null : () => _delete(account),
      ),
    ];
  }
}

enum _EditField { name, claim, logo }
