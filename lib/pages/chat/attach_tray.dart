import 'package:flutter/material.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat.dart';

/// The inline attach tray under the composer (CHAT_verified-3, `insert_types`
/// 405:2720): four outlined icon pills, gallery · camera · voice · document,
/// 16px apart and centred, each with a two-line label under it. It replaces
/// FluffyChat's "+" popup (gate L7).
///
/// The 2026-10-04 frame (456:2375) relabels the tray and adds location, poll
/// and video. Only its labels are taken: the four pills stay.
///
/// Like `ChatEmojiPicker`, it animates its height between 0 and [height] and
/// only builds its pills while [open].
class AttachTray extends StatelessWidget {
  final bool open;

  /// Camera and voice follow the composer's platform rules: no camera pill
  /// where the composer has no camera icon, no voice pill where it can't
  /// record.
  final bool showCamera;
  final bool showVoice;

  final VoidCallback onGallery;

  /// Gets the pill's context, to anchor the take-photo / record-video menu.
  final ValueChanged<BuildContext> onCamera;
  final VoidCallback onVoice;
  final VoidCallback onDocument;

  /// 405:2498: the pills sit 16px under the composer (`msg_field` ends at
  /// y 751, `insert_types` starts at 767) and 17px above the home-indicator
  /// inset (they end at y 801; 852 − 34 = 818).
  static const double topPadding = 16;
  static const double bottomPadding = 17;
  static const double spacing = 16;

  /// 456:2375: the label sits 6px under its pill, two lines of
  /// `Btn_names_TXT` (11.34px line height).
  static const double labelGap = 6;
  static const double labelHeight = 2 * 11.34;
  static const double height =
      topPadding +
      BasicButton.outlinedHeight +
      labelGap +
      labelHeight +
      bottomPadding;

  const AttachTray({
    required this.open,
    required this.onGallery,
    required this.onCamera,
    required this.onVoice,
    required this.onDocument,
    this.showCamera = true,
    this.showVoice = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return AnimatedContainer(
      duration: FluffyThemes.animationDuration,
      curve: FluffyThemes.animationCurve,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(),
      height: open ? height : 0,
      child: open
          ? OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: height,
              maxHeight: height,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: topPadding,
                  bottom: bottomPadding,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: spacing,
                  children: [
                    _LabelledPill(
                      label: l10n.gallery,
                      pill: BasicButton(
                        label: l10n.gallery,
                        variant: BasicButtonVariant.outlinedIcon,
                        icon: const TwIcon(TwIcons.pictureDoubleLandscape),
                        onPressed: onGallery,
                      ),
                    ),
                    if (showCamera)
                      _LabelledPill(
                        label: l10n.camera,
                        pill: Builder(
                          builder: (pillContext) => BasicButton(
                            label: l10n.camera,
                            variant: BasicButtonVariant.outlinedIcon,
                            icon: const TwIcon(TwIcons.camera),
                            onPressed: () => onCamera(pillContext),
                          ),
                        ),
                      ),
                    if (showVoice)
                      _LabelledPill(
                        label: l10n.voiceMessage,
                        pill: BasicButton(
                          label: l10n.voiceMessage,
                          variant: BasicButtonVariant.outlinedIcon,
                          icon: const TwIcon(TwIcons.microphone),
                          onPressed: onVoice,
                        ),
                      ),
                    _LabelledPill(
                      label: l10n.sendFile,
                      pill: BasicButton(
                        label: l10n.sendFile,
                        variant: BasicButtonVariant.outlinedIcon,
                        icon: const TwIcon(TwIcons.commonFileText),
                        onPressed: onDocument,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

/// A tray pill with its label under it, in the pill's own colour. The
/// label is visual only: the pill already carries it for semantics.
class _LabelledPill extends StatelessWidget {
  final String label;
  final Widget pill;

  const _LabelledPill({required this.label, required this.pill});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return SizedBox(
      width: BasicButton.outlinedWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AttachTray.labelGap,
        children: [
          pill,
          ExcludeSemantics(
            child: SizedBox(
              height: AttachTray.labelHeight,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tokens.btnNamesTxt.copyWith(
                  color: BasicButton.outlinedColorFor(
                    tokens,
                    Theme.of(context).brightness,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The take-photo / record-video menu that the composer's camera icon and
/// the tray's camera pill both open, anchored over [anchor] the way
/// `PopupMenuButton` places it.
Future<void> showCameraChoiceMenu(
  BuildContext anchor, {
  required ValueChanged<AddPopupMenuActions> onSelected,
}) async {
  final theme = Theme.of(anchor);
  final l10n = L10n.of(anchor);
  final button = anchor.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(
            anchor,
            rootNavigator: true,
          ).overlay!.context.findRenderObject()!
          as RenderBox;
  final position = RelativeRect.fromRect(
    Rect.fromPoints(
      button.localToGlobal(Offset.zero, ancestor: overlay),
      button.localToGlobal(
        button.size.bottomRight(Offset.zero),
        ancestor: overlay,
      ),
    ),
    Offset.zero & overlay.size,
  );

  PopupMenuItem<AddPopupMenuActions> item(
    AddPopupMenuActions value,
    IconData icon,
    String label,
  ) => PopupMenuItem(
    value: value,
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.onPrimaryContainer,
        foregroundColor: theme.colorScheme.primaryContainer,
        child: Icon(icon),
      ),
      title: Text(label),
      contentPadding: const EdgeInsets.all(0),
    ),
  );

  final choice = await showMenu<AddPopupMenuActions>(
    context: anchor,
    position: position,
    useRootNavigator: true,
    items: [
      item(
        AddPopupMenuActions.videoCamera,
        Icons.videocam_outlined,
        l10n.recordAVideo,
      ),
      item(
        AddPopupMenuActions.photoCamera,
        Icons.camera_alt_outlined,
        l10n.takeAPhoto,
      ),
    ],
  );
  if (choice != null) onSelected(choice);
}
