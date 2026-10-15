import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/pages/chat/recording_input_row.dart';
import 'package:fluffychat/pages/chat/recording_view_model.dart';
import 'package:fluffychat/utils/other_party_can_receive.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/hover_builder.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../config/themes.dart';
import 'chat.dart';
import 'input_bar.dart';

/// The chat composer slot: the select-mode actions, the voice recording row,
/// or the CHAT_verified composer (`msg_field`, 405:2533) with the attach tray
/// under it.
class ChatInputRow extends StatelessWidget {
  final ChatController controller;

  /// Height of the select-mode action row and the recording row.
  static const double height = 56.0;

  /// Lets widget tests render the phone composer (camera, microphone) on a
  /// desktop test host. Null uses [PlatformInfos].
  @visibleForTesting
  static bool? debugIsMobile;

  /// The camera icon shows where the camera popup always showed: on mobile.
  static bool get showsCamera => debugIsMobile ?? PlatformInfos.isMobile;

  /// The tray's location pill shows where FluffyChat offered location
  /// sharing: on mobile.
  static bool get canShareLocation => debugIsMobile ?? PlatformInfos.isMobile;

  /// The microphone shows where FluffyChat could record.
  static bool get canRecord =>
      debugIsMobile == true || PlatformInfos.platformCanRecord;

  /// The composer pill's radius, shared with the voice-recording preview.
  static const double fieldRadius = _Composer.fieldRadius;

  /// The composer pill's minimum height and the row's vertical padding,
  /// shared with the voice-recording row.
  static const double fieldMinHeight = _Composer.fieldMinHeight;
  static const double rowVerticalPadding = _Composer.rowVerticalPadding;

  /// The composer pill's fill, shared with the voice-recording preview.
  static Color fieldColorFor(TrustworkTokens tokens, Brightness brightness) =>
      _Composer.fieldColorFor(tokens, brightness);

  const ChatInputRow(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!controller.room.otherPartyCanReceiveMessages) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Text(
            L10n.of(context).otherPartyNotLoggedIn,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final selectedTextButtonStyle = TextButton.styleFrom(
      foregroundColor: theme.colorScheme.onTertiaryContainer,
    );

    return RecordingViewModel(
      builder: (context, recordingViewModel) {
        if (recordingViewModel.isRecording) {
          return RecordingInputRow(
            state: recordingViewModel,
            onSend: controller.onVoiceMessageSend,
          );
        }
        if (!controller.selectMode) {
          return _Composer(
            controller: controller,
            recordingViewModel: recordingViewModel,
          );
        }
        return Row(
          crossAxisAlignment: .end,
          mainAxisAlignment: .spaceBetween,
          children: <Widget>[
            if (controller.selectedEvents.every(
              (event) => event.status == EventStatus.error,
            ))
              SizedBox(
                height: height,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: controller.deleteErrorEventsAction,
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.delete_forever_outlined),
                      Text(L10n.of(context).delete),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: height,
                child: TextButton(
                  style: selectedTextButtonStyle,
                  onPressed: controller.forwardEventsAction,
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.keyboard_arrow_left_outlined),
                      Text(L10n.of(context).forward),
                    ],
                  ),
                ),
              ),
            controller.selectedEvents.length == 1
                ? controller.selectedEvents.first
                          .getDisplayEvent(controller.timeline!)
                          .status
                          .isSent
                      ? SizedBox(
                          height: height,
                          child: TextButton(
                            style: selectedTextButtonStyle,
                            onPressed: controller.replyAction,
                            child: Row(
                              children: <Widget>[
                                Text(L10n.of(context).reply),
                                const Icon(Icons.keyboard_arrow_right),
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          height: height,
                          child: TextButton(
                            style: selectedTextButtonStyle,
                            onPressed: controller.sendAgainAction,
                            child: Row(
                              children: <Widget>[
                                Text(L10n.of(context).tryToSendAgain),
                                const SizedBox(width: 4),
                                const Icon(Icons.send_outlined, size: 16),
                              ],
                            ),
                          ),
                        )
                : const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}

/// `msg_field` (405:2533 idle, 405:2357 with content): "+" · pill field ·
/// camera · microphone, or "+" · pill field · round send once there is
/// something to send. No container: the row sits on the chat background.
///
/// Sized like WhatsApp, not like the frame (27px pill, 18px icons, Inter
/// 12): a 48dp field with 16sp text, 24dp icons in 48dp tap slots and a 48dp
/// round microphone / send button.
class _Composer extends StatelessWidget {
  final ChatController controller;
  final RecordingViewModelState recordingViewModel;

  const _Composer({required this.controller, required this.recordingViewModel});

  /// The field's minimum height; it grows with up to 8 lines.
  static const double fieldMinHeight = 48;
  static const double fieldRadius = fieldMinHeight / 2;

  /// The row sits 4dp clear of the timeline above and the inset below.
  static const double rowVerticalPadding = 4;

  /// Gap between the field and the trailing buttons.
  static const double _trailingGap = 6;

  /// Row insets inside the composer container's 8px margin: "+" glyph 20dp
  /// from the edge (its slot pads it by 12), the round button 12dp.
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(
    end: 4,
  );

  /// Field text: 16sp at the default chat font size (fontSizeFactor 1.3)
  /// and below, growing with the chat's font size setting above it.
  static const double fieldFontSize = 16;
  static const double fieldLineHeightFactor = 1.25;
  static const double _defaultFontSizeFactor = 1.3;
  static double fieldFontSizeFor(double fontSizeFactor) =>
      fieldFontSize * math.max(1, fontSizeFactor / _defaultFontSizeFactor);

  /// Text starts 16dp inside the pill.
  static const double fieldTextInset = 16;

  /// Figma stacks a 40% white layer on `#0B1121` and draws the pill at 50%
  /// opacity over the background (visible ≈ #3D414E). Light mode (no frame)
  /// uses the white of the light own bubble.
  static Color fieldColorFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark
      ? Color.alphaBlend(
          tokens.white.withValues(alpha: 0.4),
          TrustworkPalette.navy,
        ).withValues(alpha: 0.5)
      : tokens.white;

  /// Idle icons: `Neutral_light` in dark. Light mode takes `Neutral_Dark2`,
  /// which reads on the light background.
  static Color iconColorFor(TrustworkTokens tokens, Brightness brightness) =>
      brightness == Brightness.dark ? tokens.neutralLight : tokens.neutralDark2;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final iconColor = iconColorFor(tokens, brightness);
    final textMessageOnly =
        controller.sendController.text.isNotEmpty ||
        controller.replyEvent != null ||
        controller.editEvent != null;
    // FluffyChat's rule: the microphone gives way to send once there is text
    // or an edit (a reply alone can still be a voice message).
    final showMicrophone =
        ChatInputRow.canRecord &&
        controller.sendController.text.isEmpty &&
        controller.editEvent == null;
    final matrix = Matrix.of(context);

    return Column(
      mainAxisSize: .min,
      children: [
        Padding(
          padding: _padding.add(
            const EdgeInsets.symmetric(vertical: rowVerticalPadding),
          ),
          child: Row(
            crossAxisAlignment: .end,
            children: [
              _ComposerIcon(
                icon: TwIcons.add,
                color: controller.showAttachTray ? tokens.accept : iconColor,
                tooltip: l10n.attach,
                onPressed: controller.attachTrayAction,
              ),
              if (matrix.isMultiAccount &&
                  matrix.hasComplexBundles &&
                  matrix.currentBundle!.length > 1)
                Container(
                  height: fieldMinHeight,
                  width: 48,
                  alignment: Alignment.center,
                  child: _ChatAccountPicker(controller),
                ),
              Expanded(child: _field(context, tokens, brightness, iconColor)),
              const SizedBox(width: _trailingGap),
              if (!showMicrophone)
                ComposerSendButton(
                  onPressed: controller.send,
                  tooltip: l10n.send,
                )
              else ...[
                if (ChatInputRow.showsCamera)
                  AnimatedContainer(
                    duration: FluffyThemes.animationDuration,
                    curve: FluffyThemes.animationCurve,
                    width: textMessageOnly ? 0 : _ComposerIcon.slotWidth,
                    height: fieldMinHeight,
                    decoration: const BoxDecoration(),
                    clipBehavior: Clip.hardEdge,
                    child: OverflowBox(
                      alignment: AlignmentDirectional.centerStart,
                      minWidth: _ComposerIcon.slotWidth,
                      maxWidth: _ComposerIcon.slotWidth,
                      child: Builder(
                        builder: (iconContext) => _ComposerIcon(
                          icon: TwIcons.camera,
                          color: iconColor,
                          tooltip: l10n.camera,
                          onPressed: () => showCameraChoiceMenu(
                            iconContext,
                            onSelected: controller.onAddPopupMenuButtonSelected,
                          ),
                        ),
                      ),
                    ),
                  ),
                HoverBuilder(
                  builder: (context, hovered) => ComposerSendButton(
                    icon: TwIcons.microphone,
                    tooltip: l10n.voiceMessage,
                    onPressed: hovered
                        ? () =>
                              recordingViewModel.startRecording(controller.room)
                        : () => ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              margin: const EdgeInsets.only(
                                bottom: ChatInputRow.height + 16,
                                left: 16,
                                right: 16,
                                top: 16,
                              ),
                              showCloseIcon: true,
                              content: Text(l10n.longPressToRecordVoiceMessage),
                            ),
                          ),
                    onLongPress: () =>
                        recordingViewModel.startRecording(controller.room),
                  ),
                ),
              ],
            ],
          ),
        ),
        AttachTray(
          open: controller.showAttachTray,
          showLocation: ChatInputRow.canShareLocation,
          onPicture: () =>
              controller.onAttachTraySelected(AddPopupMenuActions.image),
          onLocation: () =>
              controller.onAttachTraySelected(AddPopupMenuActions.location),
          onPoll: () =>
              controller.onAttachTraySelected(AddPopupMenuActions.poll),
          onVideo: () =>
              controller.onAttachTraySelected(AddPopupMenuActions.video),
          onFile: () =>
              controller.onAttachTraySelected(AddPopupMenuActions.file),
        ),
      ],
    );
  }

  /// The pill: [InputBar] (8 lines max, no hint) plus the emoji toggle as a
  /// suffix. The emoji picker has no place in the design; it is kept.
  Widget _field(
    BuildContext context,
    TrustworkTokens tokens,
    Brightness brightness,
    Color iconColor,
  ) {
    final l10n = L10n.of(context);
    final textColor = brightness == Brightness.dark
        ? tokens.white
        : tokens.onSurfaceStrong;
    final fontSize = fieldFontSizeFor(AppSettings.fontSizeFactor.value);
    // One line sits about centred in the 48dp pill (a hair under the exact
    // inset, which would render half a pixel taller); with system text
    // scaling the line grows and the pill with it.
    final lineHeight = MediaQuery.textScalerOf(
      context,
    ).scale(fontSize * fieldLineHeightFactor);
    final verticalInset = math.max(
      6.0,
      ((fieldMinHeight - lineHeight) / 2).floorToDouble() - 1,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: fieldMinHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fieldColorFor(tokens, brightness),
          borderRadius: BorderRadius.circular(fieldRadius),
        ),
        child: Row(
          crossAxisAlignment: .end,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: fieldTextInset,
                  top: verticalInset,
                  bottom: verticalInset,
                ),
                child: InputBar(
                  room: controller.room,
                  minLines: 1,
                  maxLines: 8,
                  autofocus: !PlatformInfos.isMobile,
                  keyboardType: TextInputType.multiline,
                  textInputAction:
                      AppSettings.sendOnEnter.value == true &&
                          PlatformInfos.isMobile
                      ? TextInputAction.send
                      : null,
                  onSubmitted: controller.onInputBarSubmitted,
                  onSubmitImage: controller.sendImageFromClipBoard,
                  focusNode: controller.inputFocus,
                  controller: controller.sendController,
                  style: TextStyle(
                    fontFamily: TrustworkTokens.uiFontFamily,
                    fontSize: fontSize,
                    height: fieldLineHeightFactor,
                    fontWeight: FontWeight.w400,
                    // Not the theme's bodyLarge 0.5 tracking.
                    letterSpacing: 0,
                    color: textColor,
                  ),
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    // Not the theme's 12px: the pill supplies the padding.
                    contentPadding: EdgeInsets.zero,
                    counter: SizedBox.shrink(),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    filled: false,
                  ),
                  onChanged: controller.onInputBarChanged,
                  suggestionEmojis: controller.getSuggestionEmojis(context),
                  contactsCache: Matrix.of(context).contactsCache,
                ),
              ),
            ),
            _ComposerIcon(
              iconData: controller.showEmojiPicker
                  ? Icons.keyboard
                  : Icons.add_reaction_outlined,
              color: iconColor,
              tooltip: l10n.emojis,
              onPressed: controller.emojiPickerAction,
            ),
          ],
        ),
      ),
    );
  }
}

/// A 24dp composer icon in a 48dp square tap slot.
class _ComposerIcon extends StatelessWidget {
  final TwIconData? icon;
  final IconData? iconData;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  static const double iconSize = 24;
  static const double slotWidth = _Composer.fieldMinHeight;
  static const Size _slot = Size.square(slotWidth);

  const _ComposerIcon({
    required this.color,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.iconData,
  }) : assert((icon == null) != (iconData == null));

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: _slot,
        maximumSize: _slot,
        fixedSize: _slot,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        foregroundColor: color,
      ),
      icon: icon != null
          ? TwIcon(icon, size: iconSize, color: color)
          : Icon(iconData, size: iconSize, color: color),
    );
  }
}

/// Send (405:2363): a 48dp `INFO_CALL` circle with the white arrow, in a
/// [slotWidth] × [slotHeight] slot (WhatsApp-sized; the frame's is 28px).
/// The composer's microphone uses it with [icon] and [onLongPress]. The
/// voice-recording row reuses it, with [busy] swapping the glyph for a
/// spinner while the message goes out.
class ComposerSendButton extends StatelessWidget {
  /// Null disables the button.
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String tooltip;
  final TwIconData icon;
  final bool busy;
  final double slotWidth;
  final double slotHeight;

  static const double diameter = 48;

  /// The exported arrow is 23×22 with its glyph inset; at 32 the glyph is
  /// about 24dp.
  static const double arrowSize = 32;
  static const double iconSize = 24;

  const ComposerSendButton({
    required this.onPressed,
    required this.tooltip,
    this.onLongPress,
    this.icon = TwIcons.sendArrow,
    this.busy = false,
    this.slotWidth = diameter,
    this.slotHeight = diameter,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return SizedBox(
      width: slotWidth,
      height: slotHeight,
      child: Center(
        child: IconButton(
          tooltip: tooltip,
          onPressed: busy ? null : onPressed,
          onLongPress: busy ? null : onLongPress,
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(diameter),
            maximumSize: const Size.square(diameter),
            fixedSize: const Size.square(diameter),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            backgroundColor: tokens.infoCall,
            disabledBackgroundColor: tokens.infoCall.withAlpha(128),
            foregroundColor: tokens.motifWhite,
            shape: const CircleBorder(),
          ),
          icon: busy
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.motifWhite,
                  ),
                )
              : TwIcon(
                  icon,
                  size: icon == TwIcons.sendArrow ? arrowSize : iconSize,
                  color: tokens.motifWhite,
                ),
        ),
      ),
    );
  }
}

class _ChatAccountPicker extends StatelessWidget {
  final ChatController controller;

  const _ChatAccountPicker(this.controller);

  void _popupMenuButtonSelected(String mxid, BuildContext context) {
    final client = Matrix.of(
      context,
    ).currentBundle!.firstWhere((cl) => cl!.userID == mxid, orElse: () => null);
    if (client == null) {
      Logs().w('Attempted to switch to a non-existing client $mxid');
      return;
    }
    controller.setSendingClient(client);
  }

  @override
  Widget build(BuildContext context) {
    final clients = controller.currentRoomBundle;
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: FutureBuilder<Profile>(
        future: controller.sendingClient.fetchOwnProfile(),
        builder: (context, snapshot) => PopupMenuButton<String>(
          useRootNavigator: true,
          onSelected: (mxid) => _popupMenuButtonSelected(mxid, context),
          itemBuilder: (BuildContext context) => clients
              .map(
                (client) => PopupMenuItem(
                  value: client!.userID,
                  child: FutureBuilder<Profile>(
                    future: client.fetchOwnProfile(),
                    builder: (context, snapshot) => ListTile(
                      leading: Avatar(
                        mxContent: snapshot.data?.avatarUrl,
                        name:
                            snapshot.data?.displayName ??
                            client.userID!.localpart,
                        size: 20,
                      ),
                      title: Text(snapshot.data?.displayName ?? client.userID!),
                      contentPadding: const EdgeInsets.all(0),
                    ),
                  ),
                ),
              )
              .toList(),
          child: Avatar(
            mxContent: snapshot.data?.avatarUrl,
            name:
                snapshot.data?.displayName ??
                Matrix.of(context).client.userID!.localpart,
            size: 20,
          ),
        ),
      ),
    );
  }
}
