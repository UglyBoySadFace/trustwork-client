import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';

/// Pumps [child] as the home of a themed [MaterialApp] sized to a Figma
/// frame at the snapshot's 2x scale.
Future<void> pumpDesignFrame(
  WidgetTester t,
  Widget child, {
  required Size frame,
  Brightness brightness = Brightness.dark,
}) async {
  t.view.physicalSize = frame * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    Builder(
      builder: (context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: FluffyThemes.buildTheme(context, Brightness.light),
        darkTheme: FluffyThemes.buildTheme(context, Brightness.dark),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: child,
      ),
    ),
  );
  await t.pumpAndSettle();
}
