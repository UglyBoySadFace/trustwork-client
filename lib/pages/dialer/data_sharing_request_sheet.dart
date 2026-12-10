import 'package:flutter/material.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';

/// Callee-initiated data-sharing request: the callee picks which fields to
/// ask the caller for. "Send request" pops the picked fields; the dialer
/// sends the request and shows the waiting state, the shared details and
/// errors on the call screen itself. Hosted in the dialer's local navigator
/// so it stacks above the call overlay.
class DataSharingRequestSheet extends StatefulWidget {
  const DataSharingRequestSheet({super.key});

  @override
  State<DataSharingRequestSheet> createState() =>
      _DataSharingRequestSheetState();
}

class _DataSharingRequestSheetState extends State<DataSharingRequestSheet> {
  final Map<ShareableField, bool> _selected = {
    for (final f in ShareableField.values) f: false,
  };

  Set<ShareableField> _selectedFields() => _selected.entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toSet();

  void _close([Set<ShareableField>? result]) {
    // The dialer dismisses this sheet externally when the call leaves the
    // data-sharing window; a second pop would remove the call screen route
    // from the dialer's local navigator.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    const fields = ShareableField.values;
    final selected = _selectedFields();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                l10n.dataSharingPickerTitle,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                l10n.dataSharingPickerSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final f in fields)
                    CheckboxListTile(
                      value: _selected[f] ?? false,
                      onChanged: (v) =>
                          setState(() => _selected[f] = v ?? false),
                      title: Text(f.label(l10n)),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _close,
                      child: Text(l10n.dataSharingCancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: selected.isEmpty
                          ? null
                          : () => _close(selected),
                      child: Text(l10n.dataSharingSendRequest),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
