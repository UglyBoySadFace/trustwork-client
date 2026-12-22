import 'package:dio/dio.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';

/// The middleware's answer when I try to contact someone I blocked myself.
const String youBlockedThemDetail = 'You have blocked this user';

/// What to tell the user when sending a contact request (or calling to
/// connect) failed with [e].
///
/// Being blocked by the other person is never said. Any refusal other than
/// my own block reads the same neutral "couldn't be sent", also from older
/// middleware versions that still answered "This user has blocked you".
String contactRequestErrorText(DioException e, L10n l10n) {
  final serverText = TrustworkApiService.friendlyError(e);
  if (e.response?.statusCode != 403) return serverText;
  return serverText == youBlockedThemDetail
      ? l10n.contactRequestYouBlockedThem
      : l10n.contactRequestNotSent;
}
