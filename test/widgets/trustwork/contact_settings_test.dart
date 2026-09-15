import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'trustwork_test_app.dart';

const _mxid = '@u420776836170:trustwork.onmatrix.chat';

void main() {
  for (final brightness in componentBrightnesses) {
    testWidgets('ContactSettings.full ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 393,
          child: ContactSettings(
            mxid: _mxid,
            name: 'Jméno Příjmení',
            status: 'Textovej status',
          ),
        ),
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Jméno Příjmení'), findsOneWidget);
      expect(find.text('Textovej status'), findsOneWidget);
      expect(find.text('TRUSTWORK ID: 420 776 836 170'), findsOneWidget);
      expect(find.text('CZECH REPUBLIC'), findsOneWidget);
      expect(find.text(ContactSettings.countryFlag), findsOneWidget);
      final avatar = tester.widget<Avatar>(find.byType(Avatar));
      expect(avatar.trustworkBadge, isTrue);
      expect(avatar.size, ContactSettings.fullAvatarSize);
    });

    testWidgets('ContactSettings.collapsed ($brightness)', (tester) async {
      await pumpComponent(
        tester,
        const ContactSettings(
          variant: ContactSettingsVariant.collapsed,
          mxid: _mxid,
          name: 'Jméno Příjmení',
          status: 'Textovej status',
        ),
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Jméno Příjmení'), findsNothing);
      expect(find.textContaining('TRUSTWORK ID'), findsNothing);
      expect(find.text('CZECH REPUBLIC'), findsNothing);
      expect(find.text(ContactSettings.countryFlag), findsOneWidget);
      expect(tester.widget<Avatar>(find.byType(Avatar)).trustworkBadge, isTrue);
    });
  }

  testWidgets('non-Trustwork MXID has no badge', (tester) async {
    await pumpComponent(
      tester,
      const SizedBox(
        width: 393,
        child: ContactSettings(mxid: '@alice:example.org', name: 'Alice'),
      ),
    );
    expect(tester.widget<Avatar>(find.byType(Avatar)).trustworkBadge, isFalse);
  });

  testWidgets('tapping the ID copies the MXID with feedback', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpComponent(
      tester,
      const Scaffold(
        body: ContactSettings(mxid: _mxid, name: 'Jméno Příjmení'),
      ),
    );
    await tester.tap(find.byKey(const Key('ContactSettingsCopyId')));
    await tester.pump();
    expect(copied, _mxid);
    expect(find.text('Copied to clipboard'), findsOneWidget);
  });
}
