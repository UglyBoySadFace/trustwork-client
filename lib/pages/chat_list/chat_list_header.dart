import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/client_chooser_button.dart';
import 'package:fluffychat/utils/sync_status_localization.dart';
import 'package:fluffychat/widgets/trustwork/search_field_nav_top.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import '../../widgets/matrix.dart';

class ChatListHeader extends StatelessWidget implements PreferredSizeWidget {
  final ChatListController controller;
  final bool globalSearch;

  const ChatListHeader({
    super.key,
    required this.controller,
    this.globalSearch = true,
  });

  @override
  Widget build(BuildContext context) {
    final client = Matrix.of(context).client;
    final tokens = TrustworkTokens.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      // Keeps the search bar open while the field is focused, even when the
      // text is emptied (which ends search mode in the controller).
      listenable: controller.searchFocusNode,
      builder: (context, _) => StreamBuilder(
        stream: client.onSyncStatus.stream,
        builder: (context, snapshot) {
          final status =
              client.onSyncStatus.value ??
              const SyncStatusUpdate(SyncStatus.waitingForResponse);
          final hide =
              client.onSync.value != null &&
              status.status != SyncStatus.error &&
              client.prevBatch != null;
          final searchOpen =
              controller.isSearchMode || controller.searchFocusNode.hasFocus;

          final UpperNavBar bar;
          if (searchOpen) {
            bar = UpperNavBar(
              variant: UpperNavBarVariant.search,
              backgroundColor: TopFade.colorFor(tokens),
              searchField: SearchFieldNavTop(
                controller: controller.searchController,
                focusNode: controller.searchFocusNode,
                active: theme.brightness == Brightness.light,
                hintText: hide
                    ? L10n.of(context).searchChatsRooms
                    : status.calcLocalizedString(context),
                onChanged: (text) =>
                    controller.onSearchEnter(text, globalSearch: globalSearch),
                onCancel: controller.cancelSearch,
                trailing: controller.isSearchMode && globalSearch
                    ? controller.isSearching
                          ? const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : TextButton.icon(
                              onPressed: controller.setServer,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.radiusPill,
                                  ),
                                ),
                                textStyle: tokens.btnNamesTxt,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: Text(
                                controller.searchServer ??
                                    Matrix.of(context).client.homeserver!.host,
                                maxLines: 1,
                              ),
                            )
                    : null,
              ),
            );
          } else {
            bar = UpperNavBar(
              variant: UpperNavBarVariant.logoSearch,
              backgroundColor: TopFade.colorFor(tokens),
              onSearch: controller.startSearch,
              extraActions: [
                if (!hide)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator.adaptive(
                        strokeWidth: 2,
                        value: status.progress,
                      ),
                    ),
                  ),
              ],
              menu: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ClientChooserButton(controller),
              ),
            );
          }
          return bar.sliver(pinned: FluffyThemes.isColumnMode(context));
        },
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}
