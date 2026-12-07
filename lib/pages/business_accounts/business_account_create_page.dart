import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'business_form_widgets.dart';
import 'business_widgets.dart';

/// Where the company lookup of [BusinessAccountCreatePage] stands.
enum BusinessLookupState { empty, loading, found, notFound, failed }

/// "Create a business account" (Figma 1703:26466 and its lookup states
/// 1714:4772, 1714:4985, 1714:4890, 1714:5084): the IČO is looked up in the
/// registry, which supplies the name; the account is then created and the
/// verify screen asks for the code sent to the company's Data Box.
class BusinessAccountCreatePage extends StatefulWidget {
  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  /// Test seam: starts with this logo already uploaded.
  final String? initialLogoUrl;

  const BusinessAccountCreatePage({
    this.service,
    this.initialLogoUrl,
    super.key,
  });

  /// Wait after the 8th digit before asking the registry, so a pasted or
  /// corrected IČO asks once.
  static const lookupDebounce = Duration(milliseconds: 400);

  @override
  State<BusinessAccountCreatePage> createState() =>
      _BusinessAccountCreatePageState();
}

class _BusinessAccountCreatePageState extends State<BusinessAccountCreatePage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  final _ico = TextEditingController();
  final _description = TextEditingController();
  late String? _logoUrl = widget.initialLogoUrl;
  bool _authorized = false;
  bool _submitting = false;

  BusinessLookupState _lookup = BusinessLookupState.empty;
  CompanyLookup? _company;
  String? _lookupError;
  Timer? _debounce;

  /// The IČO whose lookup is in flight; an older answer is dropped.
  String? _lookingUp;

  @override
  void dispose() {
    _debounce?.cancel();
    _ico.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onIcoChanged(String text) {
    _debounce?.cancel();
    final ico = text.replaceAll(' ', '');
    if (ico.length != 8) {
      _lookingUp = null;
      if (_lookup != BusinessLookupState.empty) {
        setState(() {
          _lookup = BusinessLookupState.empty;
          _company = null;
        });
      }
      return;
    }
    if (ico == _company?.ico || ico == _lookingUp) return;
    setState(() {
      _lookup = BusinessLookupState.loading;
      _company = null;
    });
    _debounce = Timer(
      BusinessAccountCreatePage.lookupDebounce,
      () => unawaited(_lookUp(ico)),
    );
  }

  /// Asks the registry again after it failed (outage or network); a company
  /// that wasn't found would only be not found again.
  void _retryLookup() {
    final ico = _ico.text.replaceAll(' ', '');
    if (_lookup != BusinessLookupState.failed || ico.length != 8) return;
    _debounce?.cancel();
    setState(() => _lookup = BusinessLookupState.loading);
    unawaited(_lookUp(ico));
  }

  Future<void> _lookUp(String ico) async {
    _lookingUp = ico;
    try {
      final company = await TrustworkApiService.instance.lookupCompany(ico);
      if (!mounted || _lookingUp != ico) return;
      setState(() {
        _lookup = BusinessLookupState.found;
        _company = company;
      });
    } catch (e) {
      if (!mounted || _lookingUp != ico) return;
      final code = businessErrorCode(e);
      setState(() {
        // A bad checksum is, for the user, just a wrong number.
        _lookup = code == 'company_not_found' || code == 'invalid_ico'
            ? BusinessLookupState.notFound
            : BusinessLookupState.failed;
        _lookupError = businessErrorText(e, L10n.of(context));
      });
    } finally {
      if (_lookingUp == ico) _lookingUp = null;
    }
  }

  Future<void> _editLogo() async {
    final change = await changeBusinessLogo(context, hasLogo: _logoUrl != null);
    if (change == null || !mounted) return;
    setState(() => _logoUrl = change.logoUrl);
  }

  bool get _canSubmit =>
      _lookup == BusinessLookupState.found && _authorized && !_submitting;

  Future<void> _submit() async {
    final company = _company;
    if (company == null) return;
    setState(() => _submitting = true);
    try {
      final description = _description.text.trim();
      final account = await TrustworkApiService.instance.createBusinessAccount(
        ico: company.ico,
        authorized: _authorized,
        description: description.isEmpty ? null : description,
        logoUrl: _logoUrl,
      );
      await _service.refresh().catchError((_) {});
      if (!mounted) return;
      // Back from the code screen goes to the list, where the account waits
      // for its code; the filled-in form is gone.
      context.pushReplacement(
        '$businessAccountsPath/${account.id}/verify',
        extra: account,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return BusinessScaffold(
      title: l10n.businessCreateTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          BusinessFieldLabel(l10n.businessIcoLabel),
          const SizedBox(height: 13),
          BusinessInputField(
            key: const Key('BusinessIcoField'),
            controller: _ico,
            hintText: l10n.businessIcoHint,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            enabled: !_submitting,
            onChanged: _onIcoChanged,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _retryLookup(),
          ),
          const SizedBox(height: 22),
          BusinessFieldLabel(l10n.businessCompanyDetails),
          const SizedBox(height: 5),
          ConstrainedBox(
            // Two lines (name + Data Box ID), so the form below stays put.
            constraints: const BoxConstraints(minHeight: 36),
            child: _details(context),
          ),
          const SizedBox(height: 21),
          BusinessDescriptionField(
            controller: _description,
            enabled: !_submitting,
          ),
          const SizedBox(height: 19),
          BusinessLogoField(
            logoUrl: _logoUrl,
            onEdit: _submitting ? null : _editLogo,
          ),
          const SizedBox(height: 31 - BusinessCheckboxRow.touchPadding),
          BusinessCheckboxRow(
            key: const Key('BusinessAuthorizedCheckbox'),
            value: _authorized,
            label: l10n.businessAuthorizedConfirm,
            onChanged: _submitting
                ? null
                : (value) => setState(() => _authorized = value),
          ),
          const SizedBox(height: 17 - BusinessCheckboxRow.touchPadding),
          BusinessWideButton(
            key: const Key('BusinessSendCodeButton'),
            label: l10n.businessSendCode,
            arrow: true,
            busy: _submitting,
            onPressed: _canSubmit ? _submit : null,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.businessSendCodeHelper,
            textAlign: TextAlign.center,
            style: businessFormText(
              context,
              size: 10,
              lineHeight: 12.6,
              letterSpacing: 1,
              color: BusinessFormColors.muted,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _details(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    TextStyle style({FontWeight weight = FontWeight.w400, Color? color}) =>
        businessFormText(
          context,
          size: 11,
          // The frame's text box: 18 a line, though its style says 13.86.
          lineHeight: 18,
          weight: weight,
          letterSpacing: 1.1,
          color: color ?? BusinessFormColors.muted,
        );
    Widget withIcon(Widget icon, String text, TextStyle style) => Row(
      key: const Key('BusinessLookupState'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 4), child: icon),
        const SizedBox(width: 2),
        Expanded(child: Text(text, style: style)),
      ],
    );
    switch (_lookup) {
      case BusinessLookupState.empty:
        return Text(
          l10n.businessCompanyDetailsHint,
          key: const Key('BusinessLookupState'),
          style: style(),
        );
      case BusinessLookupState.loading:
        return withIcon(
          const SizedBox.square(
            dimension: 10,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: Color(0xFF9EA1A9),
            ),
          ),
          l10n.businessLookingUp,
          style(),
        );
      case BusinessLookupState.notFound:
      case BusinessLookupState.failed:
        final message = withIcon(
          const Icon(
            Icons.error_outline,
            size: 10,
            color: BusinessFormColors.notFound,
          ),
          _lookup == BusinessLookupState.notFound
              ? l10n.businessCompanyNotFound
              : _lookupError ?? l10n.oopsSomethingWentWrong,
          style(
            weight: FontWeight.w700,
            color: BusinessFormColors.notFound.withValues(alpha: 0.6),
          ),
        );
        if (_lookup == BusinessLookupState.notFound) return message;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            message,
            // Under the text, past the 10 icon and its 2 gap.
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: InkWell(
                key: const Key('BusinessLookupRetry'),
                onTap: _submitting ? null : _retryLookup,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    l10n.tryAgain,
                    style: style(
                      weight: FontWeight.w700,
                      color: BusinessFormColors.link,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      case BusinessLookupState.found:
        final company = _company!;
        final dataBoxId = company.dataBoxId;
        return Column(
          key: const Key('BusinessLookupState'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: company.name),
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 13,
                        color: BusinessFormColors.found,
                      ),
                    ),
                  ),
                ],
              ),
              style: style(weight: FontWeight.w600, color: tokens.white),
            ),
            if (dataBoxId != null && dataBoxId.isNotEmpty)
              Text(l10n.businessDataBoxId(dataBoxId), style: style()),
          ],
        );
    }
  }
}
