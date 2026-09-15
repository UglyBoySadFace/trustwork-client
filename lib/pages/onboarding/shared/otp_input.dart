import 'package:flutter/material.dart';

import 'package:fluffychat/pages/onboarding/shared/grouped_digits_formatter.dart';
import 'package:fluffychat/widgets/layouts/onboarding_styles.dart';

/// Single 6-digit code field shown as `123 987` (`tw-on-v0--onboarding-8/-9`).
class OtpInput extends StatefulWidget {
  /// Called with the code once all [length] digits are entered.
  final void Function(String code) onCompleted;

  /// Called with the digits entered so far on every edit, before
  /// [onCompleted].
  final ValueChanged<String>? onChanged;

  /// Pre-fills the field and fires [onCompleted] on the first frame.
  /// Pass a new value (via [ValueKey]) to replace the current input.
  final String? initialCode;

  static const int length = 6;

  /// Dashed placeholder of the empty field.
  static const String placeholder = '——— ———';

  static const double width = 180;

  const OtpInput({
    required this.onCompleted,
    this.onChanged,
    this.initialCode,
    super.key,
  });

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    final code = widget.initialCode;
    if (code != null &&
        code.length == OtpInput.length &&
        GroupedDigitsFormatter.digitsOnly(code) == code) {
      _controller.text = GroupedDigitsFormatter.group(code);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onChanged?.call(code);
        widget.onCompleted(code);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final digits = GroupedDigitsFormatter.digitsOnly(text);
    widget.onChanged?.call(digits);
    if (digits.length == OtpInput.length) widget.onCompleted(digits);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: OtpInput.width,
      child: TextField(
        controller: _controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: const [
          GroupedDigitsFormatter(maxDigits: OtpInput.length),
        ],
        style: OnboardingStyles.value(context),
        cursorColor: OnboardingStyles.foreground(context),
        decoration: InputDecoration.collapsed(
          hintText: OtpInput.placeholder,
          hintStyle: OnboardingStyles.placeholder(context),
        ),
        onChanged: _onChanged,
      ),
    );
  }
}
