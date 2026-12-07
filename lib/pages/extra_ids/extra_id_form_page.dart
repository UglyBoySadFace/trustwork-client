import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:collection/collection.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'extra_id_widgets.dart';

/// Figma `Extra ID 02` (New Extra ID) and `Extra ID 4` (Edit Extra ID): label,
/// note and an optional picture. Editing adds the number on top, the picture
/// menu (change / remove), Save changes and Delete EXTRA ID.
///
/// Pops `true` when something was created, saved or deleted.
class ExtraIdFormPage extends StatefulWidget {
  /// The Extra ID to edit, or null to create one.
  final int? extraId;

  /// The Extra ID as the list had it, so the form opens filled in. Loaded
  /// from the server when missing (a deep link).
  final ExtraId? initial;

  /// Uploads a picture and returns its `mxc://` URI. For tests.
  final Future<String?> Function(BuildContext context)? pickPicture;

  const ExtraIdFormPage({
    this.extraId,
    this.initial,
    super.key,
    @visibleForTesting this.pickPicture,
  });

  bool get isEdit => extraId != null;

  @override
  State<ExtraIdFormPage> createState() => _ExtraIdFormPageState();
}

class _ExtraIdFormPageState extends State<ExtraIdFormPage> {
  final _label = TextEditingController();
  final _note = TextEditingController();
  ExtraId? _extraId;
  String? _pictureUrl;
  String? _loadError;
  bool _busy = false;

  TrustworkApiService get _api => TrustworkApiService.instance;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _fill(initial);
    } else if (widget.isEdit) {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  void _fill(ExtraId extraId) {
    _extraId = extraId;
    _label.text = extraId.label;
    _note.text = extraId.note ?? '';
    _pictureUrl = extraId.pictureUrl;
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final found = (await _api.listExtraIds()).firstWhereOrNull(
        (e) => e.id == widget.extraId,
      );
      if (!mounted) return;
      if (found == null) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _fill(found));
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = businessErrorText(e, L10n.of(context)));
      }
    }
  }

  Future<void> _choosePicture() async {
    final pick = widget.pickPicture ?? pickAndUploadBusinessLogo;
    final url = await pick(context);
    if (url == null || !mounted) return;
    setState(() => _pictureUrl = url);
  }

  Future<void> _pictureMenu() async {
    final action = await showExtraIdPictureMenu(context);
    if (!mounted) return;
    switch (action) {
      case ExtraIdPictureAction.change:
        await _choosePicture();
      case ExtraIdPictureAction.remove:
        if (await confirmRemoveExtraIdPicture(context) && mounted) {
          setState(() => _pictureUrl = null);
        }
      case null:
        break;
    }
  }

  String? get _noteValue {
    final note = _note.text.trim();
    return note.isEmpty ? null : note;
  }

  Future<void> _submit() async {
    final label = _label.text.trim();
    if (label.isEmpty) return;
    setState(() => _busy = true);
    try {
      final id = widget.extraId;
      if (id == null) {
        await _api.createExtraId(
          label: label,
          note: _noteValue,
          pictureUrl: _pictureUrl,
        );
      } else {
        await _api.updateExtraId(
          id,
          label: label,
          note: _noteValue,
          pictureUrl: _pictureUrl,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showBusinessError(context, e);
    }
  }

  Future<void> _delete() async {
    final extraId = _extraId;
    if (extraId == null) return;
    final l10n = L10n.of(context);
    final confirmed = await showOkCancelAlertDialog(
      context: context,
      title: l10n.extraIdDelete,
      message: l10n.extraIdDeleteMessage(
        extraId.label,
        formatExtraId(extraId.extraId),
      ),
      okLabel: l10n.extraIdDeleteConfirm,
      cancelLabel: l10n.cancel,
    );
    if (confirmed != OkCancelResult.ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await _api.deleteExtraId(extraId.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showBusinessError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final extraId = _extraId;
    final title = widget.isEdit ? l10n.extraIdEditTitle : l10n.extraIdNewTitle;
    if (widget.isEdit && extraId == null) {
      return BusinessScaffold(
        title: title,
        child: BusinessLoadState(error: _loadError, onRetry: _load),
      );
    }
    final helper = tokens.btnNamesTxt.copyWith(
      color: ExtraIdColors.helper,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      height: 1.3,
    );
    return BusinessScaffold(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          if (extraId == null)
            Text(l10n.extraIdsIntro, textAlign: TextAlign.center, style: helper)
          else
            _NumberHeader(extraId: extraId),
          const SizedBox(height: 24),
          ExtraIdInputBox(
            key: const Key('ExtraIdLabelField'),
            label: l10n.extraIdLabel,
            hint: l10n.extraIdLabelHint,
            controller: _label,
            maxLength: extraIdLabelMaxLength,
            enabled: !_busy,
          ),
          const SizedBox(height: 8),
          ExtraIdInputBox(
            key: const Key('ExtraIdNoteField'),
            label: l10n.extraIdNote,
            hint: l10n.extraIdNoteHint,
            controller: _note,
            maxLength: extraIdNoteMaxLength,
            maxLines: 4,
            enabled: !_busy,
          ),
          const SizedBox(height: 28),
          Text(
            l10n.extraIdPictureHeader.toUpperCase(),
            style: tokens.btnNamesTxt.copyWith(
              color: ExtraIdColors.fieldLabel,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 6),
          Text(l10n.extraIdPictureDescription, style: helper),
          const SizedBox(height: 24),
          Center(
            child: _pictureUrl == null
                ? ExtraIdAddPictureTile(
                    key: const Key('ExtraIdAddPicture'),
                    onTap: _busy ? null : _choosePicture,
                  )
                : _PictureWithMenu(
                    pictureUrl: _pictureUrl!,
                    onTap: _busy ? null : _pictureMenu,
                  ),
          ),
          const SizedBox(height: 36),
          Center(
            child: ValueListenableBuilder(
              valueListenable: _label,
              builder: (context, value, _) => BasicButton(
                key: const Key('ExtraIdSubmitButton'),
                label: widget.isEdit
                    ? l10n.extraIdSaveChanges
                    : l10n.extraIdGenerate,
                icon: _busy
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.white,
                        ),
                      )
                    : Icon(
                        widget.isEdit ? Icons.save_outlined : Icons.add_call,
                      ),
                onPressed: value.text.trim().isEmpty || _busy ? null : _submit,
              ),
            ),
          ),
          if (extraId != null) ...[
            const SizedBox(height: 48),
            const Divider(height: 1, color: ExtraIdColors.hairline),
            const SizedBox(height: 12),
            _DeleteRow(onTap: _busy ? null : _delete),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// `EXTRA ID` / `01   420 200 000 002 01` at the top of the edit screen.
class _NumberHeader extends StatelessWidget {
  final ExtraId extraId;

  const _NumberHeader({required this.extraId});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final number = tokens.ui16Medium.copyWith(
      color: tokens.white,
      fontSize: 17,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.3,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          L10n.of(context).extraIdHeader.toUpperCase(),
          style: tokens.nameList.copyWith(
            color: tokens.neutralLight,
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(formatExtraIdNumber(extraId.number), style: number),
            ),
            Flexible(
              child: ExtraIdNumberText(
                extraId.extraId,
                key: const Key('ExtraIdHeaderNumber'),
                style: number,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The picture with "Edit picture ⌄" under it; both open the picture menu.
class _PictureWithMenu extends StatelessWidget {
  final String pictureUrl;
  final VoidCallback? onTap;

  const _PictureWithMenu({required this.pictureUrl, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return InkWell(
      key: const Key('ExtraIdEditPicture'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExtraIdPicture(
              pictureUrl: pictureUrl,
              size: ExtraIdPicture.formSize,
              client: Matrix.of(context).client,
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  L10n.of(context).extraIdEditPicture,
                  style: tokens.nameList.copyWith(
                    color: ExtraIdColors.fieldLabel,
                    fontSize: 13,
                    letterSpacing: 0.2,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  color: ExtraIdColors.fieldLabel,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Red bin + "Delete EXTRA ID" over "Permanently remove this Extra ID."
class _DeleteRow extends StatelessWidget {
  final VoidCallback? onTap;

  const _DeleteRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    return InkWell(
      key: const Key('ExtraIdDelete'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.delete_outline, color: tokens.decline, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.extraIdDelete,
                    style: tokens.nameList.copyWith(
                      color: tokens.decline,
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.extraIdDeleteDescription,
                    style: tokens.btnNamesTxt.copyWith(
                      color: ExtraIdColors.helper,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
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
