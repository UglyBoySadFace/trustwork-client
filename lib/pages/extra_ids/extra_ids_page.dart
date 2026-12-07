import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'extra_id_widgets.dart';

/// Figma `Extra ID 01` (none yet) / `Extra ID 3` (list): what Extra IDs are
/// for, "Create a new Extra ID" and the user's Extra IDs with Edit.
class ExtraIdsPage extends StatefulWidget {
  /// Overrides the server call. For tests.
  final Future<List<ExtraId>> Function()? loadExtraIds;

  const ExtraIdsPage({super.key, @visibleForTesting this.loadExtraIds});

  @override
  State<ExtraIdsPage> createState() => _ExtraIdsPageState();
}

class _ExtraIdsPageState extends State<ExtraIdsPage> {
  List<ExtraId>? _extraIds;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final load =
          widget.loadExtraIds ??
          () async =>
              (await TrustworkApiService.instance.listExtraIds()).toList();
      final extraIds = await load();
      if (mounted) setState(() => _extraIds = extraIds);
    } catch (e) {
      if (mounted) {
        setState(() => _error = businessErrorText(e, L10n.of(context)));
      }
    }
  }

  Future<void> _open(String location, {Object? extra}) async {
    final changed = await context.push<bool>(location, extra: extra);
    if (changed == true && mounted) await _load();
  }

  void _copy(ExtraId extraId) async {
    final text = formatExtraId(extraId.extraId);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(L10n.of(context).extraIdCopied(text))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final extraIds = _extraIds;
    final atLimit = (extraIds?.length ?? 0) >= 99;
    return BusinessScaffold(
      title: l10n.extraIdsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          const _Intro(),
          const SizedBox(height: 28),
          Center(
            child: BasicButton(
              key: const Key('ExtraIdCreateButton'),
              label: l10n.extraIdCreateButton,
              icon: const Icon(Icons.add_call),
              onPressed: extraIds == null || atLimit
                  ? null
                  : () => _open('$extraIdsPath/new'),
            ),
          ),
          BusinessSectionHeader(l10n.extraIdsYourIds),
          if (extraIds == null)
            BusinessLoadState(error: _error, onRetry: _load)
          else
            for (final extraId in extraIds)
              _ExtraIdRow(
                key: ValueKey(extraId.id),
                extraId: extraId,
                onEdit: () =>
                    _open('$extraIdsPath/${extraId.id}', extra: extraId),
                onLongPress: () => _copy(extraId),
              ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// "Selling something online or hosting on Airbnb? ..." under the bar.
class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Text(
      L10n.of(context).extraIdsIntro,
      textAlign: TextAlign.center,
      style: tokens.btnNamesTxt.copyWith(
        color: ExtraIdColors.helper,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        height: 1.3,
      ),
    );
  }
}

/// One Extra ID: `01`, picture, number with bold suffix over its label, the
/// note on one line, and Edit.
class _ExtraIdRow extends StatelessWidget {
  final ExtraId extraId;
  final VoidCallback onEdit;
  final VoidCallback onLongPress;

  const _ExtraIdRow({
    required this.extraId,
    required this.onEdit,
    required this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final note = extraId.note;
    final secondary = tokens.nameList.copyWith(
      color: tokens.neutralLight,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
    );
    return InkWell(
      onTap: onEdit,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  formatExtraIdNumber(extraId.number),
                  style: tokens.ui16Medium.copyWith(
                    color: tokens.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ExtraIdPicture(
                        pictureUrl: extraId.pictureUrl,
                        client: Matrix.of(context).client,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExtraIdNumberText(
                              extraId.extraId,
                              style: tokens.ui16Medium.copyWith(
                                color: tokens.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              extraId.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: secondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (note != null && note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: secondary,
                    ),
                  ],
                ],
              ),
            ),
            BusinessTextAction(
              key: const Key('ExtraIdEdit'),
              label: l10n.edit,
              icon: Icons.edit_outlined,
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}
