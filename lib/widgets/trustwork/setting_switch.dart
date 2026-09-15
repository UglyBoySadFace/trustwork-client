import 'package:flutter/material.dart';

/// Figma `Setting Switches`: a non-adaptive [Switch] styled by the
/// token-driven `switchTheme` (same look on every platform).
///
/// [locked] renders "on" and ignores taps (mandatory fields such as COUNTRY).
class SettingSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool locked;

  const SettingSwitch({
    required this.value,
    this.onChanged,
    this.locked = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (locked) {
      // Keep the enabled "on" colours instead of the disabled fade.
      return IgnorePointer(child: Switch(value: true, onChanged: (_) {}));
    }
    return Switch(value: value, onChanged: onChanged);
  }
}
