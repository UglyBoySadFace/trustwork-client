import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'chat.dart';

/// The inline attach tray under the composer (CHAT_verified-3, `insert_types`
/// 405:2720): five outlined icon pills, picture · location · poll · video ·
/// file, each with a two-line label under it. It replaces FluffyChat's "+"
/// popup (gate L7). The camera and microphone stay in the composer row.
///
/// The pills sit centred in equal slots of at most [maxSlotWidth] (the
/// frame's 70pt pitch, a little more on wide screens), so five fit a 360dp
/// phone. Pills and labels are larger than the frame's, to match the
/// WhatsApp-sized composer.
///
/// Like `ChatEmojiPicker`, it animates its height between 0 and [height] and
/// only builds its pills while [open].
class AttachTray extends StatelessWidget {
  final bool open;

  /// The location pill shows where FluffyChat offered location sharing: on
  /// mobile.
  final bool showLocation;

  final VoidCallback onPicture;
  final VoidCallback onLocation;
  final VoidCallback onPoll;
  final VoidCallback onVideo;
  final VoidCallback onFile;

  static const double topPadding = 16;
  static const double bottomPadding = 16;
  static const double maxSlotWidth = 76;

  /// The label sits 6px under its pill, two lines of the tray label style.
  static const double labelGap = 6;
  static const double labelFontSize = 12;
  static const double labelLineHeight = 15;
  static const double labelHeight = 2 * labelLineHeight;
  static const double height =
      topPadding +
      BasicButton.outlinedHeight +
      labelGap +
      labelHeight +
      bottomPadding;

  const AttachTray({
    required this.open,
    required this.onPicture,
    required this.onLocation,
    required this.onPoll,
    required this.onVideo,
    required this.onFile,
    this.showLocation = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final pills = [
      (l10n.sendAPicture, TwIcons.pictureDoubleLandscape, onPicture),
      if (showLocation) (l10n.shareLocation, TwIcons.locationPin, onLocation),
      (l10n.startAPoll, TwIcons.pollBars, onPoll),
      (l10n.sendAVideo, TwIcons.videoCamera, onVideo),
      (l10n.sendAFile, TwIcons.paperclip, onFile),
    ];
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slotWidth = math.min(
                      maxSlotWidth,
                      constraints.maxWidth / pills.length,
                    );
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (label, icon, onPressed) in pills)
                          _LabelledPill(
                            width: slotWidth,
                            label: label,
                            pill: BasicButton(
                              label: label,
                              variant: BasicButtonVariant.outlinedIcon,
                              icon: TwIcon(icon),
                              onPressed: onPressed,
                            ),
                          ),
                      ],
                    );
                  },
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
  final double width;
  final String label;
  final Widget pill;

  const _LabelledPill({
    required this.width,
    required this.label,
    required this.pill,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return SizedBox(
      width: width,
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
                // Fixed height: large system text would clip the second line.
                textScaler: TextScaler.noScaling,
                style: tokens.btnNamesTxt.copyWith(
                  fontSize: AttachTray.labelFontSize,
                  height: AttachTray.labelLineHeight / AttachTray.labelFontSize,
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
