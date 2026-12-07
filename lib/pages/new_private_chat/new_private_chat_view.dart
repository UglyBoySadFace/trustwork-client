import 'package:flutter/material.dart';

import 'package:badges/badges.dart' as b;
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_widgets.dart';
import 'package:fluffychat/pages/new_private_chat/new_private_chat.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/max_width_body.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';

class NewPrivateChatView extends StatelessWidget {
  final NewPrivateChatController controller;

  const NewPrivateChatView(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchResponse = controller.searchResponse;
    final client = Matrix.of(context).client;
    final contacts = Matrix.of(context).contactsCache.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        leading: const Center(child: BackButton()),
        title: Text(L10n.of(context).addContact),
        backgroundColor: theme.scaffoldBackgroundColor,
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: Matrix.of(context).incomingContactRequestCount,
            builder: (context, count, _) => b.Badge(
              showBadge: count > 0,
              badgeContent: Text(
                count.toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 10,
                ),
              ),
              badgeStyle: b.BadgeStyle(
                badgeColor: Theme.of(context).colorScheme.primary,
              ),
              child: TextButton(
                onPressed: () => context.go('/rooms/contacts/requests'),
                child: Text(L10n.of(context).contactRequests),
              ),
            ),
          ),
        ],
      ),
      body: MaxWidthBody(
        withScrolling: false,
        innerPadding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: TextField(
                controller: controller.controller,
                onChanged: controller.searchUsers,
                decoration: InputDecoration(
                  hintText: L10n.of(context).searchForUsers,
                  filled: true,
                  fillColor: theme.colorScheme.secondaryContainer,
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.normal,
                  ),
                  prefixIcon: searchResponse == null
                      ? const Icon(Icons.search_outlined)
                      : FutureBuilder(
                          future: searchResponse,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState !=
                                ConnectionState.done) {
                              return const Padding(
                                padding: EdgeInsets.all(10.0),
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator.adaptive(
                                    strokeWidth: 1,
                                  ),
                                ),
                              );
                            }
                            return const Icon(Icons.search_outlined);
                          },
                        ),
                  suffixIcon: controller.controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear_outlined),
                          onPressed: () {
                            controller.controller.clear();
                            controller.searchUsers();
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: FluffyThemes.animationDuration,
                child: searchResponse == null
                    ? ListView(
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  theme.colorScheme.tertiaryContainer,
                              foregroundColor:
                                  theme.colorScheme.onTertiaryContainer,
                              child: const Icon(Icons.group_add_outlined),
                            ),
                            title: Text(L10n.of(context).createGroup),
                            onTap: () => context.go('/rooms/newgroup'),
                          ),
                          ListTile(
                            key: const Key('NewChatUnknownTrustworkId'),
                            leading: CircleAvatar(
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              foregroundColor:
                                  theme.colorScheme.onPrimaryContainer,
                              child: const Icon(Icons.dialpad_outlined),
                            ),
                            title: Text(
                              L10n.of(context).startChatWithUnknownTrustworkId,
                            ),
                            onTap: controller.startChatWithNumber,
                          ),
                          const Divider(),
                          if (contacts.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(L10n.of(context).noContactsYet),
                              ),
                            ),
                          for (final contact in contacts)
                            ContactListRow(
                              key: ValueKey('NewChatContact-${contact.key}'),
                              name: contact.value,
                              avatar: Avatar(
                                name: contact.value,
                                size: AvatarSize.list.dimension,
                                client: client,
                              ),
                              preview: formatTrustworkId(contact.key),
                              previewMaxLines: 1,
                              trailing: ContactListTrailing.none,
                              onTap: () => controller.openContact(
                                Profile(
                                  userId: contact.key,
                                  displayName: contact.value,
                                ),
                              ),
                            ),
                        ],
                      )
                    : FutureBuilder(
                        future: searchResponse,
                        builder: (context, snapshot) {
                          final result = snapshot.data;
                          final error = snapshot.error;
                          if (error != null) {
                            return Column(
                              mainAxisAlignment: .center,
                              children: [
                                Text(
                                  error.toLocalizedString(context),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: controller.searchUsers,
                                  icon: const Icon(Icons.refresh_outlined),
                                  label: Text(L10n.of(context).tryAgain),
                                ),
                              ],
                            );
                          }
                          if (result == null) {
                            return const Center(
                              child: CircularProgressIndicator.adaptive(),
                            );
                          }
                          if (result.isEmpty) {
                            return Column(
                              mainAxisAlignment: .center,
                              children: [
                                const Icon(Icons.search_outlined, size: 86),
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(
                                    L10n.of(context).noUsersFoundWithQuery(
                                      controller.controller.text,
                                    ),
                                    style: TextStyle(
                                      color: theme.colorScheme.primary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            );
                          }
                          return ListView.builder(
                            itemCount: result.length,
                            itemBuilder: (context, i) {
                              final contact = result[i];
                              final displayname =
                                  contact.displayName ??
                                  contact.userId.localpart ??
                                  contact.userId;
                              return ContactListRow(
                                name: displayname,
                                avatar: Avatar(
                                  name: displayname,
                                  mxContent: contact.avatarUrl,
                                  size: AvatarSize.list.dimension,
                                  client: client,
                                ),
                                preview: formatTrustworkId(contact.userId),
                                previewMaxLines: 1,
                                trailing: ContactListTrailing.none,
                                onTap: () => controller.openContact(contact),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
            if (controller.targetMxid != null ||
                controller.sendRequestStatus != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _buildSendRequestSection(context, theme),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSendRequestSection(BuildContext context, ThemeData theme) {
    final l10n = L10n.of(context);
    return switch (controller.sendRequestStatus) {
      'pending' => Row(
        children: [
          Icon(Icons.check_circle_outline, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.contactRequestSentTo(
                controller.targetMxid ?? controller.controller.text.trim(),
              ),
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
      'accepted' => Row(
        children: [
          Icon(Icons.check_circle_outline, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.alreadyConnected,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (controller.pickedMxid case final picked?) ...[
            Text(
              l10n.trustworkIdLabel(switch (controller.pickedExtraId) {
                final extraId? =>
                  '${formatTrustworkId(picked)} '
                      '${formatExtraIdNumber(extraId)}',
                null => formatTrustworkId(picked),
              }),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
          ],
          if (controller.sendRequestError != null) ...[
            Text(
              controller.sendRequestError!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: controller.initialMessageController,
            enabled: !controller.isSendingRequest,
            maxLength: 2000,
            maxLines: 3,
            minLines: 1,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: l10n.initialMessageHint,
              labelText: l10n.addAMessage,
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.circular(12),
              ),
              counterStyle: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.isSendingRequest
                      ? null
                      : controller.sendContactRequest,
                  icon: controller.isSendingRequest
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.person_add_outlined),
                  label: Text(l10n.sendContactRequest),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.isSendingRequest
                      ? null
                      : controller.callToConnect,
                  icon: const Icon(Icons.call_outlined),
                  label: Text(l10n.callToConnect),
                ),
              ),
            ],
          ),
        ],
      ),
    };
  }
}
