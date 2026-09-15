import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import '../../design_goldens/golden_harness.dart';

/// Brightnesses every component test runs in.
const componentBrightnesses = [Brightness.light, Brightness.dark];

/// Pumps [child] centred on a themed [Scaffold] (via the design harness).
Future<void> pumpComponent(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.dark,
}) => pumpDesignFrame(
  tester,
  Scaffold(body: Center(child: child)),
  frame: const Size(400, 800),
  brightness: brightness,
);
