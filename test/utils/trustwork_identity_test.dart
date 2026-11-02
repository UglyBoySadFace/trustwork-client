import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/utils/trustwork_identity.dart';

void main() {
  group('trustworkServerName', () {
    test('strips the matrix. prefix from the configured homeserver', () {
      expect(trustworkServerName, 'trustwork.onmatrix.chat');
    });
  });

  group('isTrustworkUser', () {
    test('accepts @u<digits> on the Trustwork server', () {
      expect(isTrustworkUser('@u420776836170:$trustworkServerName'), isTrue);
    });

    test('honours an explicit server name', () {
      expect(
        isTrustworkUser('@u1:example.cz', serverName: 'example.cz'),
        isTrue,
      );
      expect(isTrustworkUser('@u1:example.cz'), isFalse);
    });

    test('rejects non-Trustwork MXIDs', () {
      expect(isTrustworkUser('@alice:matrix.org'), isFalse);
      expect(isTrustworkUser('@u420:matrix.org'), isFalse);
      expect(isTrustworkUser('@user42:$trustworkServerName'), isFalse);
      expect(isTrustworkUser('@u:$trustworkServerName'), isFalse);
      expect(isTrustworkUser(''), isFalse);
    });
  });

  group('formatTrustworkId', () {
    test('groups 12 digits in threes', () {
      expect(
        formatTrustworkId('@u420776836170:trustwork.onmatrix.chat'),
        '420 776 836 170',
      );
    });

    test('odd digit counts leave a short last group', () {
      expect(formatTrustworkId('@u12345:x'), '123 45');
      expect(formatTrustworkId('@u1234567:x'), '123 456 7');
      expect(formatTrustworkId('@u7:x'), '7');
    });

    test('ignores server digits and non-digits', () {
      expect(formatTrustworkId('@u420123:s1.example42.cz'), '420 123');
      expect(formatTrustworkId('@alice:matrix.org'), '');
    });
  });

  group('trustworkMxidFromNumber', () {
    test('a typed Trustwork number becomes its MXID', () {
      expect(
        trustworkMxidFromNumber('420 776 836 170'),
        '@u420776836170:trustwork.onmatrix.chat',
      );
    });

    test('a leading + and separators are ignored', () {
      expect(
        trustworkMxidFromNumber('+420-776 836 170'),
        '@u420776836170:trustwork.onmatrix.chat',
      );
    });

    test('too short, too long or non-numeric input is no number', () {
      expect(trustworkMxidFromNumber(''), isNull);
      expect(trustworkMxidFromNumber('42077'), isNull);
      expect(trustworkMxidFromNumber('4207768361701234'), isNull);
      expect(trustworkMxidFromNumber('alice'), isNull);
      expect(trustworkMxidFromNumber('420 776 abc 170'), isNull);
    });
  });
}
