import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/business/business_accounts_service.dart';
import 'business_widgets.dart';

/// The chat-list menu's "Use a business account" (Figma `Menu`).
///
/// - acting for a business → back to personal;
/// - exactly one usable account → switch into it straight away;
/// - none or several → the Linked business accounts screen, to pick (or
///   create) one.
Future<void> toggleBusinessAccount(
  BuildContext context, {
  BusinessAccountsService? service,
}) async {
  final accounts = service ?? BusinessAccountsService.instance;
  final l10n = L10n.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);

  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  try {
    if (accounts.active != null) {
      await accounts.deactivate();
      say(l10n.businessSwitchedToPersonal);
      return;
    }
    // The cache may predate an approval or an accepted invitation.
    await accounts.refresh();
    final usable = accounts.usable;
    if (usable.length != 1) {
      await router.push(businessAccountsPath);
      return;
    }
    await accounts.activate(usable.single.id);
    say(l10n.businessSwitchedTo(usable.single.name));
  } catch (e) {
    say(businessErrorText(e, l10n));
  }
}

/// Always-visible reminder that what the user does now is done as a company:
/// a strip over the bottom bar while a business account is in use. Tapping
/// it opens the account. Renders nothing on the personal account.
class BusinessActiveBanner extends StatelessWidget {
  final BusinessAccountsService? service;

  const BusinessActiveBanner({this.service, super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = service ?? BusinessAccountsService.instance;
    return ValueListenableBuilder(
      valueListenable: accounts.accounts,
      builder: (context, _, _) {
        final active = accounts.active;
        if (active == null) return const SizedBox.shrink();
        final tokens = TrustworkTokens.of(context);
        final l10n = L10n.of(context);
        return Material(
          key: const Key('BusinessActiveBanner'),
          color: tokens.infoCall,
          child: InkWell(
            onTap: () => context.push('$businessAccountsPath/${active.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.business_outlined, color: tokens.white, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.businessActingAs(active.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.btnNamesTxt.copyWith(
                        color: tokens.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () =>
                        toggleBusinessAccount(context, service: accounts),
                    child: Text(
                      l10n.businessSwitchBack,
                      style: const TextStyle(
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
