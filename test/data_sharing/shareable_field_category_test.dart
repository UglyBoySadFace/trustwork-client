import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

void main() {
  test('every field maps to a category (nationalities hidden)', () {
    for (final field in ShareableField.values) {
      if (field == ShareableField.nationalities) {
        expect(field.category, isNull);
      } else {
        expect(field.category, isNotNull, reason: field.name);
      }
    }
  });

  test('address fields ordered by level', () {
    expect(ShareableCategory.address.fields, [
      ShareableField.country,
      ShareableField.state,
      ShareableField.street,
      ShareableField.streetFull,
    ]);
  });

  test('age fields ordered by level', () {
    expect(ShareableCategory.age.fields, [
      ShareableField.isAdult,
      ShareableField.decadeOfAge,
      ShareableField.fullAge,
    ]);
  });

  test('categories cover every categorised field exactly once', () {
    final all = ShareableCategory.values.expand((c) => c.fields).toList();
    expect(all.toSet().length, all.length);
    expect(all.length, ShareableField.values.length - 1);
  });

  test('only country is mandatory', () {
    for (final field in ShareableField.values) {
      expect(field.isMandatory, field == ShareableField.country);
    }
  });
}
