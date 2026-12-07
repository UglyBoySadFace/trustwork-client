import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'business_form_widgets.dart';
import 'business_widgets.dart';

/// "Your business account is ready" (Figma 1726:4382), shown once the code
/// was accepted. It replaced the code screen, so back returns to the list.
class BusinessVerifiedPage extends StatefulWidget {
  final int accountId;

  /// The account as the verify call returned it.
  final BusinessAccount? initial;

  /// Test seam; defaults to the app-wide service.
  final BusinessAccountsService? service;

  const BusinessVerifiedPage({
    required this.accountId,
    this.initial,
    this.service,
    super.key,
  });

  /// Where "Start using business account" lands.
  static const String chatListPath = '/rooms';

  @override
  State<BusinessVerifiedPage> createState() => _BusinessVerifiedPageState();
}

class _BusinessVerifiedPageState extends State<BusinessVerifiedPage> {
  late final BusinessAccountsService _service =
      widget.service ?? BusinessAccountsService.instance;
  bool _activating = false;

  Future<void> _startUsing() async {
    setState(() => _activating = true);
    try {
      await _service.activate(widget.accountId);
      if (mounted) context.go(BusinessVerifiedPage.chatListPath);
    } catch (e) {
      if (!mounted) return;
      setState(() => _activating = false);
      showBusinessError(context, e);
    }
  }

  void _done() =>
      context.pushReplacement('$businessAccountsPath/${widget.accountId}');

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final name =
        (_service.findById(widget.accountId) ?? widget.initial)?.name ?? '';
    return BusinessScaffold(
      title: l10n.businessAccountTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 28),
          const Center(child: BusinessSuccessBadge()),
          const SizedBox(height: 11),
          Text(
            l10n.businessReadyTitle,
            textAlign: TextAlign.center,
            style: businessFormText(
              context,
              size: 18,
              lineHeight: 22.68,
              weight: FontWeight.w700,
              color: tokens.white,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            l10n.businessReadyBody,
            textAlign: TextAlign.center,
            style: businessFormText(
              context,
              size: 12,
              lineHeight: 17,
              color: BusinessFormColors.muted,
            ),
          ),
          const SizedBox(height: 30),
          BusinessFieldLabel.plain(l10n.businessCompany),
          const SizedBox(height: 8),
          Text(
            name,
            key: const Key('BusinessVerifiedCompany'),
            style: businessFormText(
              context,
              size: 11,
              lineHeight: 13.86,
              weight: FontWeight.w700,
              color: tokens.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            l10n.businessVerifiedSuccessfully,
            style: businessFormText(
              context,
              size: 11,
              lineHeight: 13.86,
              color: BusinessFormColors.muted,
            ),
          ),
          const SizedBox(height: 30),
          BusinessWideButton(
            key: const Key('BusinessStartUsing'),
            label: l10n.businessStartUsing,
            arrow: true,
            fontWeight: FontWeight.w700,
            busy: _activating,
            onPressed: _startUsing,
          ),
          const SizedBox(height: 19),
          Center(
            child: BusinessFormLink(
              key: const Key('BusinessVerifiedDone'),
              label: l10n.done,
              onPressed: _activating ? null : _done,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// Green check of the confirmation (Figma `Success indicator`): an 86pt
/// halo at 8%, a 72pt gradient badge with a light ring and a white check.
class BusinessSuccessBadge extends StatelessWidget {
  const BusinessSuccessBadge({super.key});

  static const double size = 86;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFF009C45).withValues(alpha: 0.08),
    ),
    child: Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF25C36B), Color(0xFF009C45)],
        ),
        border: Border.all(color: const Color(0xFF59D18A)),
      ),
      child: const CustomPaint(painter: _CheckPainter()),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // The frame's 30.5×21 check, 21 in and 26 down in the 72 badge.
    final s = size.width / 72;
    final path = Path()
      ..moveTo(21 * s, 37 * s)
      ..lineTo(31.5 * s, 47 * s)
      ..lineTo(51.5 * s, 26 * s);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) => false;
}
