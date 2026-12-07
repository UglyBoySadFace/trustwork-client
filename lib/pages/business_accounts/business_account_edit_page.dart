import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'business_form_widgets.dart';
import 'business_widgets.dart';

/// The admin's edit of an approved account (Figma 1726:4435). The company
/// details come from the registry and are read-only; the description and
/// logo change at once on save.
class BusinessAccountEditPage extends StatefulWidget {
  final int accountId;

  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  const BusinessAccountEditPage({
    required this.accountId,
    this.service,
    super.key,
  });

  @override
  State<BusinessAccountEditPage> createState() =>
      _BusinessAccountEditPageState();
}

class _BusinessAccountEditPageState extends State<BusinessAccountEditPage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  final _description = TextEditingController();
  String? _logoUrl;
  bool _filled = false;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (!_fill()) unawaited(_load());
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  /// Starts the form from the account's current values, once.
  bool _fill() {
    final account = _service.findById(widget.accountId);
    if (account == null) return false;
    _description.text = account.description ?? '';
    _logoUrl = account.logoUrl;
    _filled = true;
    return true;
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      await _service.refresh();
      if (mounted) setState(_fill);
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = businessErrorText(e, L10n.of(context)));
      }
    }
  }

  Future<void> _editLogo() async {
    final change = await changeBusinessLogo(context, hasLogo: _logoUrl != null);
    if (change == null || !mounted) return;
    setState(() => _logoUrl = change.logoUrl);
  }

  /// Sends only what differs from the account; nothing changed just leaves.
  Future<void> _save(BusinessAccount account) async {
    final l10n = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final description = _description.text.trim();
    final descriptionChanged = description != (account.description ?? '');
    final logoChanged = _logoUrl != account.logoUrl;
    if (!descriptionChanged && !logoChanged) {
      context.pop();
      return;
    }
    setState(() => _saving = true);
    try {
      await TrustworkApiService.instance.updateBusinessAccount(
        account.id,
        description: descriptionChanged && description.isNotEmpty
            ? description
            : null,
        removeDescription: descriptionChanged && description.isEmpty,
        logoUrl: logoChanged ? _logoUrl : null,
        removeLogo: logoChanged && _logoUrl == null,
      );
      await _service.refresh().catchError((_) {});
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.businessChangesSaved)));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final account = _service.findById(widget.accountId);
    return BusinessScaffold(
      title: l10n.businessEditInfo,
      child: account == null || !_filled
          ? BusinessLoadState(error: _loadError, onRetry: _load)
          : _body(context, account),
    );
  }

  Widget _body(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final ico = account.ico;
    final dataBoxId = account.dataBoxId;
    TextStyle style(FontWeight weight) => businessFormText(
      context,
      size: 11,
      // The frame's lines are 19 apart, though its style says 13.92.
      lineHeight: 19,
      weight: weight,
      letterSpacing: 1.1,
      color: tokens.white,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        BusinessFieldLabel(l10n.businessCompanyDetails),
        const SizedBox(height: 8),
        Text.rich(
          key: const Key('BusinessEditDetails'),
          TextSpan(
            children: [
              TextSpan(text: account.name, style: style(FontWeight.w600)),
              // Older accounts were created before the registry check: they
              // have the name only.
              if (ico != null && ico.isNotEmpty)
                TextSpan(text: '\n${l10n.businessCompanyIco(ico)}'),
              if (dataBoxId != null && dataBoxId.isNotEmpty)
                TextSpan(text: '\n${l10n.businessDataBoxId(dataBoxId)}'),
            ],
          ),
          style: style(FontWeight.w400),
        ),
        const SizedBox(height: 32),
        BusinessDescriptionField(controller: _description, enabled: !_saving),
        const SizedBox(height: 19),
        BusinessLogoField(
          logoUrl: _logoUrl,
          onEdit: _saving ? null : _editLogo,
        ),
        const SizedBox(height: 31),
        // An older claim over the limit must be shortened before saving.
        ValueListenableBuilder(
          valueListenable: _description,
          builder: (context, value, _) => BusinessWideButton(
            key: const Key('BusinessSaveChanges'),
            label: l10n.businessSaveChanges,
            icon: const Icon(Icons.save_outlined),
            busy: _saving,
            onPressed: businessDescriptionTooLong(value.text)
                ? null
                : () => _save(account),
          ),
        ),
        const SizedBox(height: 25),
        Center(
          child: BusinessFormLink(
            key: const Key('BusinessDiscardChanges'),
            label: l10n.businessDiscardChanges,
            fontWeight: FontWeight.w600,
            underline: true,
            onPressed: _saving ? null : () => context.pop(),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
