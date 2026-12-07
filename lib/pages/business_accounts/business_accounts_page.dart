import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/message_box.dart';
import 'business_widgets.dart';

/// "Linked business accounts" (Figma `Linked Business accounts - v0…v3`):
/// create a new account, answer invitations, open the accounts I belong to.
class BusinessAccountsPage extends StatefulWidget {
  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  const BusinessAccountsPage({this.service, super.key});

  @override
  State<BusinessAccountsPage> createState() => _BusinessAccountsPageState();
}

class _BusinessAccountsPageState extends State<BusinessAccountsPage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  bool _loaded = false;
  String? _error;

  /// Invitations with an accept / decline in flight.
  final Set<int> _busy = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await _service.refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = businessErrorText(e, L10n.of(context)));
      return;
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _answer(BusinessAccount account, {required bool accept}) async {
    final l10n = L10n.of(context);
    if (!accept) {
      final confirmed = await showMessageBox(
        context: context,
        title: l10n.businessDeclineTitle,
        message: l10n.businessDeclineMessage(account.name),
        okLabel: l10n.ok,
      );
      if (confirmed != OkCancelResult.ok || !mounted) return;
    }
    setState(() => _busy.add(account.id));
    try {
      final api = TrustworkApiService.instance;
      accept
          ? await api.joinBusinessAccount(account.id)
          : await api.declineBusinessAccount(account.id);
      await _service.refresh();
    } catch (e) {
      if (mounted) showBusinessError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(account.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return BusinessScaffold(
      title: l10n.linkedBusinessAccounts,
      child: ValueListenableBuilder(
        valueListenable: _service.accounts,
        builder: (context, _, _) {
          // A warm cache renders at once; the refresh updates it in place.
          if (!_loaded && _service.accounts.value.isEmpty) {
            return BusinessLoadState(error: _error, onRetry: _load);
          }
          return _content(context);
        },
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final invitations = _service.invitations;
    final linked = _service.linked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 31),
        Center(
          child: BasicButton(
            key: const Key('BusinessCreateButton'),
            label: l10n.businessCreateNew,
            icon: const Icon(Icons.add_circle_outline, size: 28),
            horizontalPadding: 21,
            onPressed: () => context.push('$businessAccountsPath/new'),
          ),
        ),
        if (invitations.isEmpty && linked.isEmpty) ...[
          const SizedBox(height: 41),
          Text(
            l10n.businessNoneTitle.toUpperCase(),
            key: const Key('BusinessAccountsEmpty'),
            textAlign: TextAlign.center,
            style: tokens.btnNamesTxt.copyWith(
              color: tokens.onSurfaceStrong,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.businessNoneBody,
            textAlign: TextAlign.center,
            style: tokens.btnNamesTxt.copyWith(
              color: ContactListRow.secondaryColorFor(tokens),
              fontSize: ContactListRow.previewFontSize,
              height: 1.3,
              letterSpacing: 0,
            ),
          ),
        ],
        if (invitations.isNotEmpty) ...[
          const SizedBox(height: 33),
          BusinessSectionHeader(l10n.businessInvitationsSection),
          const SizedBox(height: 4),
          for (final account in invitations)
            _Invitation(
              key: ValueKey('BusinessInvitation-${account.id}'),
              account: account,
              busy: _busy.contains(account.id),
              onAccept: () => _answer(account, accept: true),
              onDecline: () => _answer(account, accept: false),
            ),
        ],
        if (linked.isNotEmpty) ...[
          SizedBox(height: invitations.isEmpty ? 33 : 34),
          BusinessSectionHeader(l10n.linkedBusinessAccounts),
          const SizedBox(height: 8),
          for (final account in linked)
            _LinkedRow(
              key: ValueKey('BusinessLinked-${account.id}'),
              account: account,
              // Still waiting for its code: straight back to entering it.
              onTap: () => context.push(
                account.status ==
                        BusinessAccountsService.statusPendingVerification
                    ? '$businessAccountsPath/${account.id}/verify'
                    : '$businessAccountsPath/${account.id}',
              ),
            ),
        ],
        const SizedBox(height: 32),
      ],
    );
  }
}

/// Row hairline of the business lists: `Dark Motif Blue` at 30%.
BoxDecoration _rowLine(TrustworkTokens tokens) => BoxDecoration(
  border: Border(
    bottom: BorderSide(
      color: tokens.motifBlue.withValues(alpha: ContactListRow.dividerAlpha),
    ),
  ),
);

class _Invitation extends StatelessWidget {
  final BusinessAccount account;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _Invitation({
    required this.account,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 17),
      decoration: _rowLine(tokens),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BusinessIdentityRow(
            name: account.name,
            subtitle: l10n.businessInvitedToJoin,
            logoUrl: account.logoUrl,
          ),
          Padding(
            // Under the text column: logo tile + gap.
            padding: const EdgeInsets.only(
              left: BusinessLogo.listSize + ContactListRow.avatarGap - 8,
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                BusinessAcceptButton(
                  label: l10n.accept,
                  onPressed: busy ? null : onAccept,
                ),
                BusinessDestructiveButton(
                  label: l10n.decline,
                  onPressed: busy ? null : onDecline,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedRow extends StatelessWidget {
  final BusinessAccount account;
  final VoidCallback onTap;

  const _LinkedRow({required this.account, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final subtitle = switch (account.status) {
      BusinessAccountsService.statusPendingVerification =>
        l10n.businessStatusAwaitingCode,
      BusinessAccountsService.statusPending => l10n.businessStatusPending,
      BusinessAccountsService.statusRejected => l10n.businessStatusRejected,
      _ => businessRoleLine(l10n, account),
    };
    return DecoratedBox(
      decoration: _rowLine(tokens),
      child: BusinessIdentityRow(
        name: account.name,
        subtitle: subtitle,
        logoUrl: account.logoUrl,
        onTap: onTap,
        trailing: account.isActive == true
            ? Text(
                l10n.businessInUse.toUpperCase(),
                style: tokens.btnNamesTxt.copyWith(
                  color: tokens.accept,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              )
            : null,
      ),
    );
  }
}
