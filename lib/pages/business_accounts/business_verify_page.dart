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

/// "Verify your company" (Figma 1724:4382, wrong code 1724:4456): the code
/// the registry sent to the company's Data Box. Leaving keeps the account;
/// it waits in the list until verified.
class BusinessVerifyPage extends StatefulWidget {
  final int accountId;

  /// The account as the create call returned it, shown until the list has
  /// it.
  final BusinessAccount? initial;

  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  const BusinessVerifyPage({
    required this.accountId,
    this.initial,
    this.service,
    super.key,
  });

  @override
  State<BusinessVerifyPage> createState() => _BusinessVerifyPageState();
}

class _BusinessVerifyPageState extends State<BusinessVerifyPage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  final _code = TextEditingController();
  String? _error;
  String? _loadError;
  bool _verifying = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
    if (_account == null) unawaited(_load());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  BusinessAccount? get _account =>
      _service.findById(widget.accountId) ?? widget.initial;

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      await _service.refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = businessErrorText(e, L10n.of(context)));
      }
    }
  }

  String _lastCode = '';

  /// Editing the code clears the last error; the boxes go back to grey.
  void _onCodeChanged() {
    if (_code.text == _lastCode) return;
    _lastCode = _code.text;
    setState(() => _error = null);
  }

  Future<void> _verify() async {
    final l10n = L10n.of(context);
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final account = await TrustworkApiService.instance.verifyBusinessAccount(
        widget.accountId,
        _code.text,
      );
      await _service.refresh().catchError((_) {});
      if (!mounted) return;
      // The code screen is done with: back from the confirmation goes to the
      // list.
      context.pushReplacement(
        '$businessAccountsPath/${account.id}/verified',
        extra: account,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = businessErrorText(e, l10n);
      });
    }
  }

  Future<void> _resend() async {
    final l10n = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _resending = true);
    try {
      await TrustworkApiService.instance.resendBusinessVerificationCode(
        widget.accountId,
      );
      if (!mounted) return;
      // A new code unlocks the attempts: start over.
      _code.clear();
      setState(() => _error = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.businessCodeResent)));
    } catch (e) {
      if (mounted) showBusinessError(context, e);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return ValueListenableBuilder(
      valueListenable: _service.accounts,
      builder: (context, _, _) {
        final account = _account;
        return BusinessScaffold(
          title: l10n.businessVerifyTitle,
          child: account == null
              ? BusinessLoadState(error: _loadError, onRetry: _load)
              : _body(context, account),
        );
      },
    );
  }

  Widget _body(BuildContext context, BusinessAccount account) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final dataBoxId = account.dataBoxId;
    final busy = _verifying || _resending;
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        BusinessFieldLabel.plain(l10n.businessCompany),
        const SizedBox(height: 8),
        Text(
          account.name,
          key: const Key('BusinessVerifyCompany'),
          style: businessFormText(
            context,
            size: 11,
            lineHeight: 13.86,
            weight: FontWeight.w700,
            color: tokens.white,
          ),
        ),
        if (dataBoxId != null && dataBoxId.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            l10n.businessDataBoxId(dataBoxId),
            style: businessFormText(
              context,
              size: 11,
              lineHeight: 13.86,
              color: BusinessFormColors.muted,
            ),
          ),
        ],
        const SizedBox(height: 36),
        Text(
          l10n.businessVerifyInstruction,
          style: businessFormText(
            context,
            size: 10,
            lineHeight: 17,
            color: BusinessFormColors.muted,
          ),
        ),
        const SizedBox(height: 36),
        BusinessFieldLabel.plain(l10n.businessVerificationCode),
        const SizedBox(height: 25),
        BusinessCodeInput(
          key: const Key('BusinessCodeInput'),
          controller: _code,
          error: error != null,
          enabled: !busy,
          onSubmitted: _code.text.length == BusinessCodeInput.length && !busy
              ? (_) => _verify()
              : null,
        ),
        if (error != null) ...[
          const SizedBox(height: 10),
          Row(
            key: const Key('BusinessCodeError'),
            children: [
              const Icon(
                Icons.error_outline,
                size: 22,
                color: BusinessFormColors.codeError,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  error,
                  style: businessFormText(
                    context,
                    size: 10,
                    lineHeight: 12.6,
                    weight: FontWeight.w700,
                    color: BusinessFormColors.codeError,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ] else
          const SizedBox(height: 48),
        BusinessWideButton(
          key: const Key('BusinessVerifyButton'),
          label: l10n.businessVerifyButton,
          arrow: true,
          fontWeight: FontWeight.w700,
          busy: _verifying,
          onPressed: _code.text.length == BusinessCodeInput.length && !busy
              ? _verify
              : null,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                l10n.businessCodeNotReceived,
                style: businessFormText(
                  context,
                  size: 10,
                  lineHeight: 12.6,
                  color: BusinessFormColors.muted,
                ),
              ),
            ),
            const SizedBox(width: 16),
            BusinessFormLink(
              key: const Key('BusinessResendCode'),
              label: l10n.businessResendCode,
              onPressed: busy ? null : _resend,
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

/// Eight boxes for the Data Box code (Figma `Digit 1`–`Digit 8`: 35×41,
/// 1px `#A3AABD`, 16/700 white). One hidden field takes the typing and a
/// paste; letters become capitals, anything but A–Z and 0–9 (spaces,
/// dashes) is dropped.
class BusinessCodeInput extends StatefulWidget {
  final TextEditingController controller;
  final bool error;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  const BusinessCodeInput({
    required this.controller,
    this.error = false,
    this.enabled = true,
    this.onSubmitted,
    super.key,
  });

  static const int length = 8;
  static const double boxWidth = 35;
  static const double boxHeight = 41;
  static const double gap = 8;

  @override
  State<BusinessCodeInput> createState() => _BusinessCodeInputState();
}

class _BusinessCodeInputState extends State<BusinessCodeInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final style = businessFormText(
      context,
      size: 16,
      lineHeight: 20.16,
      weight: FontWeight.w700,
      color: tokens.white,
    );
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final code = value.text;
        return Stack(
          children: [
            Row(
              children: [
                for (var i = 0; i < BusinessCodeInput.length; i++) ...[
                  if (i > 0) const SizedBox(width: BusinessCodeInput.gap),
                  Container(
                    width: BusinessCodeInput.boxWidth,
                    height: BusinessCodeInput.boxHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.error
                            ? BusinessFormColors.codeError
                            : _focus.hasFocus && i == code.length
                            ? BusinessFormColors.link
                            : BusinessFormColors.input,
                      ),
                    ),
                    child: Text(i < code.length ? code[i] : '', style: style),
                  ),
                ],
              ],
            ),
            Positioned.fill(
              child: Opacity(
                // Takes the input and the paste menu; the boxes show it.
                opacity: 0,
                child: TextField(
                  key: const Key('BusinessCodeField'),
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: true,
                  showCursor: false,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textCapitalization: TextCapitalization.characters,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: const [BusinessCodeFormatter()],
                  onSubmitted: widget.onSubmitted,
                  decoration: const InputDecoration.collapsed(hintText: null),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Capitals, A–Z and 0–9 only, at most [BusinessCodeInput.length].
class BusinessCodeFormatter extends TextInputFormatter {
  const BusinessCodeFormatter();

  static final _notAllowed = RegExp('[^A-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var code = newValue.text.toUpperCase().replaceAll(_notAllowed, '');
    if (code.length > BusinessCodeInput.length) {
      code = code.substring(0, BusinessCodeInput.length);
    }
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }
}
