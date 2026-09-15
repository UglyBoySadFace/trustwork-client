import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

void main() {
  test('every TwIcons asset exists and parses as SVG', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(TwIcons.values, hasLength(19));
    for (final icon in TwIcons.values) {
      final svg = await rootBundle.loadString(icon.assetPath);
      expect(svg, contains('<svg'), reason: icon.assetPath);
      final info = await vg.loadPicture(SvgStringLoader(svg), null);
      expect(info.size, const Size(24, 24), reason: icon.assetPath);
      info.picture.dispose();
    }
  });

  for (final brightness in componentBrightnesses) {
    testWidgets('TwIcon renders every icon tinted ($brightness)', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        Wrap(
          children: [
            for (final icon in TwIcons.values)
              TwIcon(icon, color: Colors.blue, size: 20),
          ],
        ),
        brightness: brightness,
      );
      expect(find.byType(TwIcon), findsNWidgets(TwIcons.values.length));
      final pictures = tester.widgetList<SvgPicture>(find.byType(SvgPicture));
      for (final p in pictures) {
        expect(p.width, 20);
        expect(
          p.colorFilter,
          const ColorFilter.mode(Colors.blue, BlendMode.srcIn),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
