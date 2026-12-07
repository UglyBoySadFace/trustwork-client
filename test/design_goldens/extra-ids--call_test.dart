// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/dialer/view_model/caller_identity_view_model.dart';
import 'package:fluffychat/pages/dialer/widgets/incoming_call_view.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';

/// Extra IDs 1738:4694: a stranger calling through one of my Extra IDs.
/// The Extra ID's picture and "CALLING BECAUSE: <LABEL>" lead, the caller's
/// avatar shrinks to 48 so the ID line stays where it is on Dark-2.
///
/// Expected differences from the design PNG: no picture uploaded, so the
/// image placeholder (116 instead of the 128 frame, the icon about as big);
/// the shared data rows as the app renders them; no status bar.
void main() {
  testWidgets('extra-ids--call', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 50);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: FluffyThemes.buildTheme(context, Brightness.dark),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TrustworkBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: IncomingCallView(
                identity: CallerIdentity(
                  peerMxid: '@u420776836170:trustwork.onmatrix.chat',
                  name: 'Unknown  Withlongname',
                  trustworkId: '420 776 836 170',
                  isContact: false,
                  isOutgoing: false,
                  extraId: ExtraIdStamp(
                    (b) => b
                      ..number = 1
                      ..extraId = '42077683617001'
                      ..label = 'Extra ID label',
                  ),
                ),
                sharedData: SharedData(
                  (b) => b
                    ..country = 'Czech Republic'
                    ..fullAge = 47
                    ..state = 'Smíchov',
                ),
                onDecline: () {},
                onAnswer: () {},
                onMessage: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('CALLING BECAUSE: EXTRA ID LABEL'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/extra-ids--call.png'),
    );
    await tester.pump(const Duration(seconds: 1));
  });
}
