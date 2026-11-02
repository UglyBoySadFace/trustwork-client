import 'package:flutter/material.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';

/// The digits typed on a [Dialpad].
class DialpadController extends ValueNotifier<String> {
  DialpadController() : super('');

  void type(String digit) => value = '$value$digit';

  void backspace() {
    if (value.isEmpty) return;
    value = value.substring(0, value.length - 1);
  }

  void clear() => value = '';

  /// `420776836170` → `420 776 836 170`.
  static String format(String digits) => [
    for (var i = 0; i < digits.length; i += 3)
      digits.substring(i, i + 3 > digits.length ? digits.length : i + 3),
  ].join(' ');
}

/// Number display plus a phone keypad for typing a Trustwork number, as in
/// the dialer of a regular phone app. [action] sits under the 0 key (start
/// the call or chat); backspace sits to its right, holding it clears all.
class Dialpad extends StatelessWidget {
  final DialpadController controller;

  /// Shown in the number display while nothing is typed.
  final String hint;
  final Widget action;

  const Dialpad({
    required this.controller,
    required this.hint,
    required this.action,
    super.key,
  });

  static const Map<String, String> _letters = {
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
  };

  static const double keyHeight = 56;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final fg = tokens.onSurfaceStrong;

    Widget key(String digit) => Expanded(
      child: InkWell(
        key: Key('DialpadKey-$digit'),
        borderRadius: BorderRadius.circular(keyHeight / 2),
        onTap: () => controller.type(digit),
        child: SizedBox(
          height: keyHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                digit,
                style: TextStyle(
                  fontSize: 26,
                  height: 1.1,
                  color: fg,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                _letters[digit] ?? '',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1,
                  color: tokens.neutralLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Widget row(List<Widget> children) => Row(children: children);
    const gap = Expanded(child: SizedBox(height: keyHeight));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<String>(
          valueListenable: controller,
          builder: (context, digits, _) => Container(
            width: double.infinity,
            height: 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: tokens.motifBlue.withValues(alpha: 0.12),
            child: digits.isEmpty
                ? Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: tokens.neutralLight),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      DialpadController.format(digits),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Column(
            children: [
              row([key('1'), key('2'), key('3')]),
              row([key('4'), key('5'), key('6')]),
              row([key('7'), key('8'), key('9')]),
              row([gap, key('0'), gap]),
              row([
                gap,
                Expanded(
                  child: SizedBox(
                    height: keyHeight + 8,
                    child: Center(child: action),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: keyHeight,
                    child: Center(
                      // No tooltip: it would take the long press.
                      child: Semantics(
                        button: true,
                        label: MaterialLocalizations.of(
                          context,
                        ).deleteButtonTooltip,
                        child: InkWell(
                          key: const Key('DialpadBackspace'),
                          customBorder: const CircleBorder(),
                          onTap: controller.backspace,
                          onLongPress: controller.clear,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Icon(Icons.backspace_outlined, color: fg),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}
