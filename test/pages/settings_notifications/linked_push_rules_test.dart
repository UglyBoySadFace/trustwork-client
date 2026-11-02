import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/settings_notifications/push_rule_extensions.dart';

void main() {
  test('the 1:1 chat toggle also switches the encrypted 1:1 rule', () {
    expect(linkedPushRuleIds('.m.rule.room_one_to_one'), [
      '.m.rule.room_one_to_one',
      '.m.rule.encrypted_room_one_to_one',
    ]);
  });

  test('the group message toggle also switches the encrypted group rule', () {
    expect(linkedPushRuleIds('.m.rule.message'), [
      '.m.rule.message',
      '.m.rule.encrypted',
    ]);
  });

  test('other rules switch alone', () {
    expect(linkedPushRuleIds('.m.rule.call'), ['.m.rule.call']);
  });
}
