import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:fluffychat/utils/date_time_extension.dart';

/// The chat day divider (CHAT_verified "Čtv. 23. 10."): label format and
/// the calendar-day rule that places it.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('cs');
    await initializeDateFormatting('en');
  });

  group('dayDividerLabel', () {
    // Thursday.
    final date = DateTime(2025, 10, 23, 18, 56);

    test('cs: capitalised short weekday, then d. M.', () {
      expect(date.dayDividerLabel('cs'), 'Čt 23. 10.');
    });

    test('en: short weekday, then d. M.', () {
      expect(date.dayDividerLabel('en'), 'Thu 23. 10.');
    });

    test('single-digit day and month stay unpadded', () {
      expect(DateTime(2026, 3, 1).dayDividerLabel('en'), 'Sun 1. 3.');
    });
  });

  group('isSameLocalDay', () {
    test('same day, hours apart', () {
      expect(
        DateTime(2025, 10, 23, 0, 1).isSameLocalDay(DateTime(2025, 10, 23, 23)),
        isTrue,
      );
    });

    test('across midnight, minutes apart', () {
      expect(
        DateTime(
          2025,
          10,
          23,
          23,
          59,
        ).isSameLocalDay(DateTime(2025, 10, 24, 0, 1)),
        isFalse,
      );
    });

    test('same day and month in another year', () {
      expect(
        DateTime(2024, 10, 23).isSameLocalDay(DateTime(2025, 10, 23)),
        isFalse,
      );
    });

    test('compares in local time', () {
      final local = DateTime(2025, 10, 23, 12);
      expect(local.toUtc().isSameLocalDay(local), isTrue);
    });
  });
}
