import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';

void main() {
  test('dark and light tokens resolve with design values', () {
    expect(TrustworkTokens.dark.motifBlue, const Color(0xFF3B5CB6));
    expect(TrustworkTokens.dark.navBarBottom, const Color(0xFF121C36));
    expect(TrustworkTokens.light.navBarBottom, const Color(0xFFDFE8FF));
    expect(TrustworkTokens.light.infoWindow, const Color(0xFFBCCEFF));
    expect(TrustworkTokens.dark.callerName.fontSize, 24);
    expect(TrustworkTokens.dark.callerName.fontFamily, 'PlusJakartaSans');
    expect(TrustworkTokens.dark.ui16Medium.fontFamily, 'Inter');
    expect(TrustworkTokens.dark.bgGrad.colors, hasLength(3));
    expect(TrustworkTokens.light.bgGrad.stops!.last, closeTo(0.8606, 1e-4));
  });

  test('chat text style matches the Figma `chat` style', () {
    for (final tokens in [TrustworkTokens.dark, TrustworkTokens.light]) {
      final chat = tokens.chat;
      expect(chat.fontFamily, 'PlusJakartaSans');
      expect(chat.fontWeight, FontWeight.w500);
      expect(chat.fontSize, 9);
      expect(chat.height, 12 / 9);
      expect(chat.letterSpacing, 0.18);
    }
    final lerped = TrustworkTokens.dark.lerp(TrustworkTokens.light, 0.5);
    expect(lerped.chat.fontSize, 9);
    expect(
      TrustworkTokens.dark
          .copyWith(chat: const TextStyle(fontSize: 10))
          .chat
          .fontSize,
      10,
    );
  });

  test('lerp does not throw', () {
    for (final t in [0.0, 0.5, 1.0]) {
      final result = TrustworkTokens.dark.lerp(TrustworkTokens.light, t);
      expect(result, isA<TrustworkTokens>());
    }
    expect(TrustworkTokens.dark.lerp(null, 0.5), TrustworkTokens.dark);
  });

  test('figma gradient handles map to alignments', () {
    expect(
      TrustworkTokens.figmaHandleToAlignment(0, 0),
      const Alignment(-1, -1),
    );
    expect(TrustworkTokens.figmaHandleToAlignment(1, 1), const Alignment(1, 1));
    expect(
      TrustworkTokens.figmaHandleToAlignment(0.5, 0.25),
      const Alignment(0, -0.5),
    );
  });

  testWidgets('buildTheme registers the extension for both brightnesses', (
    tester,
  ) async {
    late ThemeData dark;
    late ThemeData light;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          dark = FluffyThemes.buildTheme(context, Brightness.dark);
          light = FluffyThemes.buildTheme(context, Brightness.light);
          return const SizedBox();
        },
      ),
    );
    expect(dark.extension<TrustworkTokens>(), TrustworkTokens.dark);
    expect(light.extension<TrustworkTokens>(), TrustworkTokens.light);
    expect(dark.colorScheme.primary, TrustworkTokens.dark.motifBlue);
    expect(dark.colorScheme.error, TrustworkTokens.dark.decline);
    expect(light.colorScheme.onSurface, const Color(0xFF0B1121));
    expect(dark.textTheme.headlineSmall?.fontSize, 24);
  });
}
