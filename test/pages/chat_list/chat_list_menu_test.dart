import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/pages/chat_list/client_chooser_button.dart';

void main() {
  test('the ⋮ menu has no Archive entry and ends with Settings', () {
    expect(chatListMenuActions(showSpaces: false, showDonate: false), [
      SettingsAction.newGroup,
      SettingsAction.setStatus,
      SettingsAction.invite,
      SettingsAction.settings,
    ]);
  });

  test('spaces and donate stay above Settings when offered', () {
    expect(chatListMenuActions(showSpaces: true, showDonate: true), [
      SettingsAction.newGroup,
      SettingsAction.setStatus,
      SettingsAction.invite,
      SettingsAction.spaces,
      SettingsAction.support,
      SettingsAction.settings,
    ]);
  });
}
