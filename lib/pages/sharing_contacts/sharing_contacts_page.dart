import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';

/// "Individual" sharing settings from My Info: pick an accepted contact,
/// then edit what that contact sees (`/me/sharing/:contactId`).
class SharingContactsPage extends StatelessWidget {
  const SharingContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.sectionHead,
          title: l10n.chooseContact,
          onBack: FluffyThemes.isColumnMode(context)
              ? null
              : () => Navigator.of(context).maybePop(),
          backgroundColor: TopFade.colorFor(tokens),
        ),
        body: ValueListenableBuilder(
          valueListenable: matrix.contactsCache.revision,
          builder: (context, _, _) {
            final contacts = matrix.contactsCache.entries.toList()
              ..sort(
                (a, b) =>
                    a.value.toLowerCase().compareTo(b.value.toLowerCase()),
              );
            if (contacts.isEmpty) {
              return Padding(
                key: const Key('SharingContactsEmpty'),
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.noContactsYet,
                  textAlign: TextAlign.center,
                  style: tokens.nameList.copyWith(color: tokens.neutralLight),
                ),
              );
            }
            return MaxWidthBody(
              withScrolling: false,
              child: ListView.builder(
                itemCount: contacts.length,
                itemBuilder: (context, i) {
                  final contact = contacts[i];
                  return ContactListRow(
                    key: ValueKey('SharingContact-${contact.key}'),
                    name: contact.value,
                    avatar: Avatar(
                      name: contact.value,
                      size: AvatarSize.list.dimension,
                      client: matrix.client,
                    ),
                    preview: contact.key,
                    previewMaxLines: 1,
                    trailing: ContactListTrailing.none,
                    // Relative: this page is under /me and under Settings.
                    onTap: () => context.push(
                      '${GoRouterState.of(context).uri.path}/'
                      '${Uri.encodeComponent(contact.key)}',
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
