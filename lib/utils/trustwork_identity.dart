import 'package:fluffychat/config/app_config.dart';

/// Matrix server name of the Trustwork homeserver, derived from
/// [AppConfig.matrixHomeserver] (`https://matrix.trustwork.onmatrix.chat` →
/// `trustwork.onmatrix.chat`, matching the middleware's `MATRIX_SERVER_NAME`).
String get trustworkServerName {
  final host = Uri.parse(AppConfig.matrixHomeserver).host;
  return host.startsWith('matrix.') ? host.substring('matrix.'.length) : host;
}

final RegExp _trustworkMxid = RegExp(r'^@u(\d+):(.+)$');

/// True for accounts on the Trustwork homeserver (`@u420…`), which exist only
/// after Bank iD verification. [serverName] defaults to [trustworkServerName].
bool isTrustworkUser(String mxid, {String? serverName}) {
  final match = _trustworkMxid.firstMatch(mxid);
  return match != null && match.group(2) == (serverName ?? trustworkServerName);
}

/// `@u420776836170:server` → `420 776 836 170`: the localpart's digits in
/// groups of 3 from the left. Returns an empty string when there are none.
String formatTrustworkId(String mxid) {
  final colon = mxid.indexOf(':');
  final localpart = colon == -1 ? mxid : mxid.substring(0, colon);
  final digits = localpart.replaceAll(RegExp(r'\D'), '');
  final groups = <String>[
    for (var i = 0; i < digits.length; i += 3)
      digits.substring(i, i + 3 > digits.length ? digits.length : i + 3),
  ];
  return groups.join(' ');
}

/// A typed Trustwork number: digits, spaces, dashes and a leading `+`.
final RegExp _typedNumber = RegExp(r'^\+?[\d \-]+$');

/// `420 776 836 170` → `@u420776836170:<server>`: the MXID behind a Trustwork
/// number typed on the dialpad. Null unless it has 9 to 15 digits (E.164).
String? trustworkMxidFromNumber(String input, {String? serverName}) {
  final text = input.trim();
  if (!_typedNumber.hasMatch(text)) return null;
  final digits = text.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 9 || digits.length > 15) return null;
  return '@u$digits:${serverName ?? trustworkServerName}';
}
