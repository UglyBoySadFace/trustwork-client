import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/data_sharing/data_sharing_approval_card.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import '../../widgets/trustwork/trustwork_test_app.dart';

void main() {
  const provide = Key('DataSharingApprovalCardProvide');
  const decline = Key('DataSharingApprovalCardDecline');

  Finder rowSwitch(String id) => find.descendant(
    of: find.byKey(ValueKey('DataSharingApprovalCardRow-$id')),
    matching: find.byType(Switch),
  );

  VoidCallback? onTapOf(WidgetTester tester, Key key) => tester
      .widget<InkWell>(
        find.descendant(of: find.byKey(key), matching: find.byType(InkWell)),
      )
      .onTap;

  Future<void> pumpCard(
    WidgetTester tester, {
    List<ShareableField> fields = const [
      ShareableField.country,
      ShareableField.state,
      ShareableField.streetFull,
      ShareableField.isAdult,
    ],
    Map<ShareableField, bool> defaults = const {},
    Future<String?> Function(Set<ShareableField>)? onShare,
    Future<void> Function()? onDecline,
    Brightness brightness = Brightness.dark,
  }) => pumpComponent(
    tester,
    DataSharingApprovalCard(
      fields: fields,
      defaults: defaults,
      onShare: onShare ?? (_) async => null,
      onDecline: onDecline ?? () async {},
    ),
    brightness: brightness,
  );

  test('rowsFor groups by category, most specific field last', () {
    final rows = DataSharingApprovalCard.rowsFor({
      ShareableField.isAdult,
      ShareableField.streetFull,
      ShareableField.nationalities,
      ShareableField.country,
    });
    expect(rows.map((r) => r.id), ['address', 'age', 'nationalities']);
    expect(rows[0].fields, [ShareableField.country, ShareableField.streetFull]);
    expect(rows[0].top, ShareableField.streetFull);
    expect(rows[1].top, ShareableField.isAdult);
  });

  test('sensitivity mapping', () {
    expect(ShareableField.streetFull.sensitivity, ShareSensitivity.high);
    expect(ShareableField.street.sensitivity, ShareSensitivity.high);
    expect(ShareableField.fullAge.sensitivity, ShareSensitivity.high);
    expect(ShareableField.state.sensitivity, ShareSensitivity.low);
    expect(ShareableField.country.sensitivity, ShareSensitivity.low);
    expect(ShareableField.decadeOfAge.sensitivity, ShareSensitivity.low);
    expect(ShareableField.isAdult.sensitivity, ShareSensitivity.low);
  });

  for (final brightness in componentBrightnesses) {
    testWidgets('one row per category with sensitivity ($brightness)', (
      tester,
    ) async {
      await pumpCard(
        tester,
        brightness: brightness,
        defaults: {
          ShareableField.country: true,
          ShareableField.state: true,
          ShareableField.streetFull: true,
        },
      );
      expect(
        find.text('THE OTHER SIDE WANTS TO KNOW MORE\nTO CONNECT WITH YOU'),
        findsOneWidget,
      );
      expect(find.text('Full address • HIGH'), findsOneWidget);
      expect(find.text('Adult or minor • LOW'), findsOneWidget);
      expect(find.byType(Switch), findsNWidgets(2));
      expect(tester.widget<Switch>(rowSwitch('address')).value, isTrue);
      expect(tester.widget<Switch>(rowSwitch('age')).value, isFalse);
      expect(find.text('Provide & continue'), findsOneWidget);
      expect(find.text('Decline & end call'), findsOneWidget);
    });
  }

  testWidgets('a row starts off unless every field in it is on', (
    tester,
  ) async {
    await pumpCard(tester, defaults: {ShareableField.country: true});
    expect(tester.widget<Switch>(rowSwitch('address')).value, isFalse);
  });

  testWidgets('provide is disabled until a row is on', (tester) async {
    await pumpCard(tester);
    expect(onTapOf(tester, provide), isNull);
    await tester.tap(rowSwitch('age'));
    await tester.pump();
    expect(onTapOf(tester, provide), isNotNull);
  });

  testWidgets('provide sends every field of the rows that are on only', (
    tester,
  ) async {
    Set<ShareableField>? shared;
    await pumpCard(
      tester,
      defaults: {
        ShareableField.country: true,
        ShareableField.state: true,
        ShareableField.streetFull: true,
      },
      onShare: (selected) async {
        shared = selected;
        return null;
      },
    );
    await tester.tap(find.byKey(provide));
    await tester.pump();
    expect(shared, {
      ShareableField.country,
      ShareableField.state,
      ShareableField.streetFull,
    });
    // Busy until the host removes the card.
    expect(onTapOf(tester, decline), isNull);
  });

  testWidgets('a share error is shown and the card becomes usable again', (
    tester,
  ) async {
    await pumpCard(
      tester,
      defaults: {ShareableField.isAdult: true},
      onShare: (_) async => 'sharing failed',
    );
    await tester.tap(find.byKey(provide));
    await tester.pump();
    expect(find.text('sharing failed'), findsOneWidget);
    expect(onTapOf(tester, provide), isNotNull);
    expect(onTapOf(tester, decline), isNotNull);
  });

  testWidgets('decline invokes the callback', (tester) async {
    var declined = false;
    await pumpCard(tester, onDecline: () async => declined = true);
    await tester.tap(find.byKey(decline));
    await tester.pump();
    expect(declined, isTrue);
  });

  testWidgets('the card turns red while decline is pressed', (tester) async {
    await pumpCard(tester);
    Color? fill() =>
        (tester
                    .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                    .decoration
                as BoxDecoration?)
            ?.color;
    expect(fill(), TrustworkTokens.dark.infoWindow);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(decline)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(fill(), TrustworkTokens.dark.declineWindowFill);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(fill(), TrustworkTokens.dark.infoWindow);
  });
}
