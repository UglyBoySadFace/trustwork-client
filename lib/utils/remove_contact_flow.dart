import 'package:flutter/material.dart';

import 'package:dio/dio.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/contact_room_cleanup.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// Asks to confirm, then removes [mxid] as a contact: `DELETE /contacts`,
/// leaves the rooms shared 1:1 with them and refreshes the contacts cache.
/// Returns true once removed; shows a snackbar and returns false on a
/// middleware error. Shared by chat details and the contact page.
Future<bool> confirmAndRemoveContact(BuildContext context, String mxid) async {
  final l10n = L10n.of(context);
  final theme = Theme.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.removeContact),
      content: Text(l10n.removeContactConfirmation),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.removeContact),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  final matrix = Matrix.of(context);
  try {
    await TrustworkApiService.instance.removeContact(mxid);
    await leaveSharedContactRooms(matrix.client, mxid);
    await matrix.contactsCache.refresh(matrix.store);
    return true;
  } on DioException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(TrustworkApiService.friendlyError(e))),
      );
    }
    return false;
  }
}
