import 'package:flutter/foundation.dart';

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

/// Digits of a Trustwork number (`420 776 836 170`).
const int trustworkNumberLength = 12;

/// Digits of an Extra ID: a Trustwork number plus a two-digit suffix
/// (`420 776 836 170 01`).
const int extraIdLength = trustworkNumberLength + 2;

/// Who a number typed on the dialpad reaches: the account behind it and,
/// when it was one of their Extra IDs, the suffix (1–99).
@immutable
class TrustworkDialTarget {
  final String mxid;
  final int? extraId;

  const TrustworkDialTarget(this.mxid, {this.extraId});

  @override
  bool operator ==(Object other) =>
      other is TrustworkDialTarget &&
      other.mxid == mxid &&
      other.extraId == extraId;

  @override
  int get hashCode => Object.hash(mxid, extraId);

  @override
  String toString() => 'TrustworkDialTarget($mxid, extraId: $extraId)';
}

/// `420 776 836 170` → `@u420776836170:<server>`; an Extra ID
/// `420 776 836 170 01` → the same account with `extraId` 1 (suffix `00` is
/// the number itself). Null unless it has exactly 12 digits (a Trustwork
/// number) or 14 (an Extra ID), so a mistyped one is refused on the spot.
TrustworkDialTarget? trustworkDialTarget(String input, {String? serverName}) {
  final text = input.trim();
  if (!_typedNumber.hasMatch(text)) return null;
  var digits = text.replaceAll(RegExp(r'\D'), '');
  if (digits.length != trustworkNumberLength &&
      digits.length != extraIdLength) {
    return null;
  }
  int? extraId;
  if (digits.length == extraIdLength) {
    extraId = int.parse(digits.substring(trustworkNumberLength));
    digits = digits.substring(0, trustworkNumberLength);
    if (extraId == 0) extraId = null;
  }
  return TrustworkDialTarget(
    '@u$digits:${serverName ?? trustworkServerName}',
    extraId: extraId,
  );
}

/// The MXID behind a Trustwork number (or one of its Extra IDs) typed on the
/// dialpad. See [trustworkDialTarget].
String? trustworkMxidFromNumber(String input, {String? serverName}) =>
    trustworkDialTarget(input, serverName: serverName)?.mxid;
