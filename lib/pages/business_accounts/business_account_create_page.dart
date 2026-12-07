import 'dart:async';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_text_input_dialog.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'business_widgets.dart';

/// Draft of a new business account (Figma `Linked Business accounts - v01
/// creation`): name, claim and logo are collected one by one, shown for
/// editing, then submitted for approval.
class BusinessAccountCreatePage extends StatefulWidget {
  const BusinessAccountCreatePage({super.key});

  @override
  State<BusinessAccountCreatePage> createState() =>
      _BusinessAccountCreatePageState();
}

class _BusinessAccountCreatePageState extends State<BusinessAccountCreatePage> {
  String _name = '';
  String _description = '';
  String? _logoUrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // The design opens with the "Create a business account" input boxes.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_wizard()));
  }

  Future<void> _wizard() async {
    if (!await _editName(creating: true)) {
      // Nothing entered: there is no draft to show.
      if (mounted && _name.isEmpty) context.pop();
      return;
    }
    await _editDescription(creating: true);
  }

  Future<bool> _editName({bool creating = false}) async {
    final l10n = L10n.of(context);
    final input = await showTextInputDialog(
      context: context,
      title: creating ? l10n.businessCreateTitle : l10n.businessEditNameTitle,
      labelText: l10n.businessNameLabel,
      hintText: l10n.businessNameHint,
      initialText: _name,
      okLabel: l10n.ok,
      cancelLabel: l10n.cancel,
      maxLength: businessTextMaxLength,
      validator: (text) => text.trim().isEmpty ? l10n.businessNameHint : null,
    );
    if (input == null || !mounted) return false;
    setState(() => _name = input.trim());
    return true;
  }

  Future<void> _editDescription({bool creating = false}) async {
    final l10n = L10n.of(context);
    final input = await showTextInputDialog(
      context: context,
      title: creating ? l10n.businessCreateTitle : l10n.businessEditClaimTitle,
      labelText: l10n.businessClaimLabel,
      hintText: l10n.businessClaimHint,
      initialText: _description,
      okLabel: l10n.ok,
      cancelLabel: l10n.cancel,
      maxLength: businessTextMaxLength,
      minLines: 1,
      maxLines: 4,
    );
    if (input == null || !mounted) return;
    setState(() => _description = input.trim());
  }

  Future<void> _editLogo() async {
    final change = await changeBusinessLogo(context, hasLogo: _logoUrl != null);
    if (change == null || !mounted) return;
    setState(() => _logoUrl = change.logoUrl);
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final account = await TrustworkApiService.instance.createBusinessAccount(
        name: _name,
        description: _description.isEmpty ? null : _description,
        logoUrl: _logoUrl,
      );
      await BusinessAccountsService.instance.refresh().catchError((_) {});
      if (!mounted) return;
      // The draft is gone: back from the new account returns to the list.
      context.pushReplacement('$businessAccountsPath/${account.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    return BusinessScaffold(
      title: l10n.linkedBusinessAccounts,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          BusinessIdentityRow(
            name: _name.isEmpty ? l10n.businessNameLabel : _name,
            logoUrl: _logoUrl,
            editableLogo: true,
            onLogoTap: _submitting ? null : _editLogo,
            trailing: BusinessTextAction(
              key: const Key('BusinessCreateEditName'),
              label: l10n.edit,
              icon: Icons.edit_outlined,
              onPressed: _submitting ? null : _editName,
            ),
          ),
          BusinessClaim(
            description: _description,
            trailing: BusinessTextAction(
              key: const Key('BusinessCreateEditClaim'),
              label: l10n.edit,
              icon: Icons.edit_outlined,
              onPressed: _submitting ? null : _editDescription,
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: BasicButton(
              key: const Key('BusinessSubmitButton'),
              label: l10n.businessSubmitForApproval,
              icon: _submitting
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.white,
                      ),
                    )
                  : const Icon(Icons.assignment_turned_in_outlined),
              onPressed: _name.isEmpty || _submitting ? null : _submit,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
