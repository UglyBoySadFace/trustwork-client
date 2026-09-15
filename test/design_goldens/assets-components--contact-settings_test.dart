// ignore_for_file: file_names

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'golden_harness.dart';

const _slug = 'assets-components--contact-settings';

/// CONTACT_settings component sheet (light): collapsed on top, full below.
///
/// Expected differences from the design PNG: the frame is taller (425×460
/// instead of 425×206) because `full` is built with the Dark-6 page
/// proportions (centered name, status, 125px avatar, ID block), not the
/// component's compact side-by-side row; initials instead of the photo; the
/// flag emoji renders as a box.
void main() {
  testWidgets(_slug, (tester) async {
    const mxid = '@u420776836170:trustwork.onmatrix.chat';
    await pumpDesignFrame(
      tester,
      Builder(
        builder: (context) {
          final tokens = TrustworkTokens.of(context);
          final divider = Divider(
            color: tokens.infoCall.withValues(alpha: 0.3),
          );
          return Material(
            color: tokens.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 16),
                      child: ContactSettings(
                        variant: ContactSettingsVariant.collapsed,
                        mxid: mxid,
                        name: 'Ten Velkej Vopičák',
                      ),
                    ),
                  ),
                  divider,
                  const SizedBox(height: 12),
                  const ContactSettings(mxid: mxid, name: 'Ten Velkej Vopičák'),
                  const SizedBox(height: 12),
                  divider,
                ],
              ),
            ),
          );
        },
      ),
      frame: const Size(425, 460),
      brightness: Brightness.light,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$_slug.png'),
    );
  });
}
