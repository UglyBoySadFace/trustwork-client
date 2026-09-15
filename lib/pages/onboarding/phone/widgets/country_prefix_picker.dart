import 'dart:math';

import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/onboarding/phone/model/country_prefix.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Flag + dial code box (`tw-on-v0--onboarding-5`); tapping opens a bottom
/// sheet listing [CountryPrefix.all].
class CountryPrefixPicker extends StatelessWidget {
  final CountryPrefix value;
  final ValueChanged<CountryPrefix> onChanged;

  const CountryPrefixPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  static const double height = 36;

  static Color strokeFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark ? tokens.neutralDark2 : tokens.infoWindow;

  Future<void> _open(BuildContext context) async {
    final selected = await showModalBottomSheet<CountryPrefix>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              L10n.of(context).onboardingSelectCountryPrefix,
              style: TrustworkTokens.of(context).heads,
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final prefix in CountryPrefix.all)
                    ListTile(
                      leading: Text(
                        prefix.flagEmoji,
                        style: OnboardingStyles.flag(context),
                      ),
                      title: Text(prefix.isoCode),
                      trailing: Text(prefix.dialCode),
                      selected: prefix == value,
                      onTap: () => Navigator.of(context).pop(prefix),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null && selected != value) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    return Semantics(
      button: true,
      label: L10n.of(context).onboardingCountryPrefix,
      value: value.dialCode,
      child: InkWell(
        onTap: () => _open(context),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            border: Border.all(color: strokeFor(tokens, brightness)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value.flagEmoji, style: OnboardingStyles.flag(context)),
              const SizedBox(width: 6),
              Text(value.dialCode, style: OnboardingStyles.value(context)),
              const SizedBox(width: 2),
              Transform.rotate(
                angle: pi / 2,
                child: TwIcon(
                  TwIcons.chevronRight,
                  size: 12,
                  color: tokens.neutralLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
