import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'trustwork_test_app.dart';

/// Vectors exported from Figma keep their design size; the hand-authored
/// icons are 24×24, except the 3dots, drawn 1:1 from Figma's `3dots`, and
/// the hand-drawn tray icons, drawn at 18 to match the exported tray icons.
const _exportedSizes = <TwIconData, Size>{
  TwIcons.dotsVertical: Size(5, 23),
  TwIcons.add: Size(18, 18),
  TwIcons.camera: Size(18, 18),
  TwIcons.microphone: Size(18, 18),
  TwIcons.pictureDoubleLandscape: Size(18, 18),
  TwIcons.commonFileText: Size(18, 18),
  TwIcons.locationPin: Size(18, 18),
  TwIcons.pollBars: Size(18, 18),
  TwIcons.videoCamera: Size(18, 18),
  TwIcons.paperclip: Size(18, 18),
  TwIcons.checkDouble: Size(6, 6),
  TwIcons.sendArrow: Size(23, 22),
  TwIcons.brushArrow: Size(12, 12),
  TwIcons.pauseCircle: Size(28, 28),
};

void main() {
  test('every TwIcons asset exists and parses as SVG', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(TwIcons.values, hasLength(38));
    for (final icon in TwIcons.values) {
      final svg = await rootBundle.loadString(icon.assetPath);
      expect(svg, contains('<svg'), reason: icon.assetPath);
      final info = await vg.loadPicture(SvgStringLoader(svg), null);
      expect(
        info.size,
        _exportedSizes[icon] ?? const Size(24, 24),
        reason: icon.assetPath,
      );
      info.picture.dispose();
    }
  });

  test('exported icons render visible pixels (clip paths resolve)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final icon in _exportedSizes.keys) {
      final svg = await rootBundle.loadString(icon.assetPath);
      final info = await vg.loadPicture(SvgStringLoader(svg), null);
      // Rasterise at 4x so the 6px tick still covers whole pixels.
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..scale(4)
        ..drawPicture(info.picture);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        (info.size.width * 4).ceil(),
        (info.size.height * 4).ceil(),
      );
      final bytes = await image.toByteData();
      var opaque = 0;
      for (var i = 3; i < bytes!.lengthInBytes; i += 4) {
        if (bytes.getUint8(i) > 0) opaque++;
      }
      expect(opaque, greaterThan(0), reason: icon.assetPath);
      image.dispose();
      picture.dispose();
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
