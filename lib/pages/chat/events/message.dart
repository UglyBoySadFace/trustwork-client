import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:matrix/matrix.dart';
import 'package:swipe_to_action/swipe_to_action.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/adaptive_bottom_sheet.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/file_description.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/string_color.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/member_actions_popup_menu_button.dart';
import '../../../config/app_config.dart';
import 'bubble_meta.dart';
import 'bubble_tail.dart';
import 'chat_bubble.dart';
import 'day_divider.dart';
import 'message_content.dart';
import 'message_reactions.dart';
import 'reply_content.dart';
import 'state_message.dart';

class Message extends StatelessWidget {
  /// Event types that group with a neighbour from the same sender.
  static const Set<String> _groupedTypes = {
    EventTypes.Message,
    EventTypes.Sticker,
    EventTypes.Encrypted,
  };

  final Event event;
  final Event? nextEvent;
  final Event? previousEvent;
  final bool displayReadMarker;
  final void Function(Event) onSelect;
  final void Function(Event) onInfoTab;
  final void Function(String) scrollToEventId;
  final void Function() onSwipe;
  final void Function() onMention;
  final void Function() onEdit;
  final void Function(String eventId)? enterThread;
  final bool longPressSelect;
  final bool selected;
  final bool singleSelected;
  final Timeline timeline;
  final bool highlightMarker;
  final bool animateIn;
  final void Function()? resetAnimateIn;
  final bool wallpaperMode;
  final void Function()? onExpand;
  final bool isCollapsed;

  const Message(
    this.event, {
    this.nextEvent,
    this.previousEvent,
    this.displayReadMarker = false,
    this.longPressSelect = false,
    required this.onSelect,
    required this.onInfoTab,
    required this.scrollToEventId,
    required this.onSwipe,
    this.selected = false,
    required this.onEdit,
    required this.singleSelected,
    required this.timeline,
    this.highlightMarker = false,
    this.animateIn = false,
    this.resetAnimateIn,
    this.wallpaperMode = false,
    required this.onMention,
    this.onExpand,
    required this.enterThread,
    this.isCollapsed = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!{
      EventTypes.Message,
      EventTypes.Sticker,
      EventTypes.Encrypted,
      EventTypes.CallInvite,
      PollEventContent.startType,
      'com.trustwork.contact_request',
      'com.trustwork.contact_accepted',
      'com.trustwork.data_request',
      'com.trustwork.group_invite',
      'com.trustwork.suggestion_created',
    }.contains(event.type)) {
      if (event.type.startsWith('m.call.')) {
        return const SizedBox.shrink();
      }
      return StateMessage(event, onExpand: onExpand, isCollapsed: isCollapsed);
    }

    if (event.type == EventTypes.Message &&
        event.messageType == EventTypes.KeyVerificationRequest) {
      return StateMessage(event);
    }

    final matrix = Matrix.of(context);
    final client = matrix.client;
    final tokens = TrustworkTokens.of(context);
    final ownMessage = event.senderId == client.userID;
    final tone = bubbleToneFor(
      event.senderId,
      ownUserId: client.userID,
      contacts: matrix.contactsCache,
    );

    // The list is reversed: nextEvent is the older neighbour (drawn above),
    // previousEvent the newer one (drawn below). A group is a run of
    // messages from one sender within an hour on the same day; only its
    // last (newest) bubble gets a tail, only its first shows avatar and name.
    final nextEventSameSender =
        nextEvent != null &&
        _groupedTypes.contains(nextEvent!.type) &&
        nextEvent!.senderId == event.senderId &&
        event.originServerTs.sameEnvironment(nextEvent!.originServerTs) &&
        event.originServerTs.isSameLocalDay(nextEvent!.originServerTs);

    final previousEventSameSender =
        previousEvent != null &&
        _groupedTypes.contains(previousEvent!.type) &&
        previousEvent!.senderId == event.senderId &&
        previousEvent!.originServerTs.sameEnvironment(event.originServerTs) &&
        previousEvent!.originServerTs.isSameLocalDay(event.originServerTs);

    // The target's view of a contact request (CHAT_unknown, plan 21) draws
    // its own system row and incoming bubble; the requester's card stays in
    // an own bubble.
    final drawsOwnBubble = event.type == contactRequestEventType && !ownMessage;

    // Sender avatars and names only in groups (CHAT_verified logic delta 6).
    // An incoming request isn't in m.direct before accept, but it is 1:1.
    final showSender =
        !ownMessage && !event.room.isDirectChat && !drawsOwnBubble;

    final textColor = ChatBubble.foregroundFor(tone, tokens, theme.brightness);
    // Links keep their underline and take the bubble's text colour, which
    // reads on all three bubble colours.
    final linkColor = textColor;

    final displayEvent = event.getDisplayEvent(timeline);
    final noBubble =
        ({
              MessageTypes.Video,
              MessageTypes.Image,
              MessageTypes.Sticker,
            }.contains(event.messageType) &&
            event.fileDescription == null &&
            !event.redacted) ||
        (event.messageType == MessageTypes.Text &&
            event.relationshipType == null &&
            event.onlyEmotes &&
            event.numberEmotes > 0 &&
            event.numberEmotes <= 3);

    // Text-like content wraps at the design's 200px text box; media, files,
    // polls and the Trustwork cards keep FluffyChat's wider limit.
    final richContent =
        !event.redacted &&
        (event.type == PollEventContent.startType ||
            event.type.startsWith('com.trustwork.') ||
            {
              MessageTypes.Image,
              MessageTypes.Video,
              MessageTypes.Audio,
              MessageTypes.File,
              MessageTypes.Location,
            }.contains(event.messageType));

    final failed = ownMessage && displayEvent.status.isError;
    final meta = BubbleMeta(
      time: event.originServerTs.localizedTimeOfDay(context),
      tone: tone,
      delivery: bubbleDeliveryOf(event, events: timeline.events),
      // Readable on the red bubble of a failed message, and on the chat
      // background under content drawn without a bubble.
      color: failed
          ? tokens.white
          : noBubble
          ? tokens.onSurfaceStrong.withValues(alpha: DayDivider.labelAlpha)
          : null,
    );

    final resetAnimateIn = this.resetAnimateIn;
    var animateIn = this.animateIn;

    final sentReactions = <String>{};
    if (singleSelected) {
      sentReactions.addAll(
        event
            .aggregatedEvents(timeline, RelationshipTypes.reaction)
            .where(
              (event) =>
                  event.senderId == event.room.client.userID &&
                  event.type == 'm.reaction',
            )
            .map(
              (event) => event.content
                  .tryGetMap<String, Object?>('m.relates_to')
                  ?.tryGet<String>('key'),
            )
            .whereType<String>(),
      );
    }

    final hasReactions = event.hasAggregatedEvents(
      timeline,
      RelationshipTypes.reaction,
    );

    final threadChildren = event.aggregatedEvents(
      timeline,
      RelationshipTypes.thread,
    );

    final showReactionPicker =
        singleSelected &&
        canSendInRoom(event.room, Matrix.of(context).contactsCache);

    final enterThread = this.enterThread;

    final bubbleContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ChatBubble.contentGap,
      children: <Widget>[
        if (event.inReplyToEventId(includingFallback: false) != null)
          FutureBuilder<Event?>(
            future: event.getReplyEvent(timeline),
            builder: (BuildContext context, snapshot) {
              final replyEvent = snapshot.hasData
                  ? snapshot.data!
                  : Event(
                      eventId: event.inReplyToEventId() ?? '\$fake_event_id',
                      content: {'msgtype': 'm.text', 'body': '...'},
                      senderId: event.senderId,
                      type: 'm.room.message',
                      room: event.room,
                      status: EventStatus.sent,
                      originServerTs: DateTime.now(),
                    );
              return Material(
                color: Colors.transparent,
                borderRadius: ReplyContent.borderRadius,
                child: InkWell(
                  borderRadius: ReplyContent.borderRadius,
                  onTap: () => scrollToEventId(replyEvent.eventId),
                  child: AbsorbPointer(
                    child: ReplyContent(
                      replyEvent,
                      ownMessage: ownMessage,
                      timeline: timeline,
                      foregroundColor: noBubble ? null : textColor,
                    ),
                  ),
                ),
              );
            },
          ),
        MessageContent(
          displayEvent,
          textColor: textColor,
          linkColor: linkColor,
          onInfoTab: onInfoTab,
          borderRadius: BorderRadius.circular(ChatBubble.radius),
          timeline: timeline,
          selected: selected,
        ),
        if (event.hasAggregatedEvents(timeline, RelationshipTypes.edit))
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4.0,
            children: [
              Icon(
                Icons.edit_outlined,
                color: textColor.withAlpha(164),
                size: 14,
              ),
              Text(
                displayEvent.originServerTs.localizedTimeShort(context),
                style: TextStyle(color: textColor.withAlpha(164), fontSize: 11),
              ),
            ],
          ),
      ],
    );

    final bubble = drawsOwnBubble
        ? bubbleContent
        : noBubble
        // Lined up with the bubbles, whose tail slot it leaves empty.
        ? Padding(
            padding: EdgeInsetsDirectional.only(
              start: ownMessage ? 0 : BubbleTail.size,
              end: ownMessage ? BubbleTail.size : 0,
            ),
            child: MetaFooter(content: bubbleContent, meta: meta),
          )
        : ChatBubble(
            tone: tone,
            tail: !previousEventSameSender,
            color: failed ? tokens.decline : null,
            maxContentWidth: richContent
                ? FluffyThemes.columnWidth * 1.5
                : null,
            meta: meta,
            child: bubbleContent,
          );

    // Where a bubble without a sender avatar starts: past the tail slot.
    final contentInset =
        (showSender ? Avatar.defaultSize : 0) + BubbleTail.size;

    return Center(
      child: Swipeable(
        key: ValueKey(event.eventId),
        background: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.0),
          child: Center(child: Icon(Icons.check_outlined)),
        ),
        direction: AppSettings.swipeRightToLeftToReply.value
            ? SwipeDirection.endToStart
            : SwipeDirection.startToEnd,
        onSwipe: (_) => onSwipe(),
        child: Container(
          constraints: const BoxConstraints(
            maxWidth: FluffyThemes.maxTimelineWidth,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 8.0,
            vertical: ChatBubble.spacing / 2,
          ),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: ownMessage ? .end : .start,
            children: <Widget>[
              StatefulBuilder(
                builder: (context, setState) {
                  if (animateIn && resetAnimateIn != null) {
                    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                      animateIn = false;
                      setState(resetAnimateIn);
                    });
                  }
                  return AnimatedSize(
                    duration: FluffyThemes.animationDuration,
                    curve: FluffyThemes.animationCurve,
                    clipBehavior: Clip.none,
                    alignment: ownMessage
                        ? AlignmentDirectional.bottomEnd
                        : AlignmentDirectional.bottomStart,
                    child: animateIn
                        ? const SizedBox(height: 0, width: double.infinity)
                        : Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                top: 0,
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: InkWell(
                                  hoverColor: longPressSelect
                                      ? Colors.transparent
                                      : null,
                                  enableFeedback: !selected,
                                  onTap: longPressSelect
                                      ? null
                                      : () => onSelect(event),
                                  borderRadius: BorderRadius.circular(
                                    AppConfig.borderRadius / 2,
                                  ),
                                  child: Material(
                                    borderRadius: BorderRadius.circular(
                                      AppConfig.borderRadius / 2,
                                    ),
                                    color: selected || highlightMarker
                                        ? theme.colorScheme.secondaryContainer
                                              .withAlpha(128)
                                        : Colors.transparent,
                                  ),
                                ),
                              ),
                              Row(
                                crossAxisAlignment: .start,
                                mainAxisAlignment: ownMessage
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  if (longPressSelect && !event.redacted)
                                    SizedBox(
                                      height: 32,
                                      width: Avatar.defaultSize,
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        tooltip: L10n.of(context).select,
                                        icon: Icon(
                                          selected
                                              ? Icons.check_circle
                                              : Icons.circle_outlined,
                                        ),
                                        onPressed: () => onSelect(event),
                                      ),
                                    )
                                  else if (showSender && nextEventSameSender)
                                    const SizedBox(width: Avatar.defaultSize)
                                  else if (showSender)
                                    FutureBuilder<User?>(
                                      future: event.fetchSenderUser(),
                                      builder: (context, snapshot) {
                                        final user =
                                            snapshot.data ??
                                            event.senderFromMemoryOrFallback;
                                        return Avatar(
                                          mxContent: user.avatarUrl,
                                          name: matrix.contactsCache.label(
                                            event.senderId,
                                          ),
                                          onTap: () =>
                                              showMemberActionsPopupMenu(
                                                context: context,
                                                user: user,
                                                onMention: onMention,
                                              ),
                                          presenceUserId: user.stateKey,
                                          presenceBackgroundColor: wallpaperMode
                                              ? Colors.transparent
                                              : null,
                                        );
                                      },
                                    ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: .start,
                                      mainAxisSize: .min,
                                      children: [
                                        if (showSender && !nextEventSameSender)
                                          Padding(
                                            padding:
                                                const EdgeInsetsDirectional.only(
                                                  start: BubbleTail.size,
                                                  bottom: 4,
                                                ),
                                            child: FutureBuilder<User?>(
                                              future: event.fetchSenderUser(),
                                              builder: (context, snapshot) {
                                                final displayname = matrix
                                                    .contactsCache
                                                    .label(event.senderId);
                                                return Text(
                                                  displayname,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        (theme.brightness ==
                                                            Brightness.light
                                                        ? displayname.color
                                                        : displayname
                                                              .lightColorText),
                                                    shadows: !wallpaperMode
                                                        ? null
                                                        : [
                                                            const Shadow(
                                                              offset: Offset(
                                                                0.0,
                                                                0.0,
                                                              ),
                                                              blurRadius: 3,
                                                              color:
                                                                  Colors.black,
                                                            ),
                                                          ],
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                );
                                              },
                                            ),
                                          ),
                                        Align(
                                          alignment: ownMessage
                                              ? AlignmentDirectional.topEnd
                                              : AlignmentDirectional.topStart,
                                          child: GestureDetector(
                                            onLongPress: longPressSelect
                                                ? null
                                                : () {
                                                    HapticFeedback.heavyImpact();
                                                    onSelect(event);
                                                  },
                                            child: AnimatedOpacity(
                                              opacity: animateIn
                                                  ? 0
                                                  : event.messageType ==
                                                            MessageTypes
                                                                .BadEncrypted ||
                                                        event.status.isSending
                                                  ? 0.5
                                                  : 1,
                                              duration: FluffyThemes
                                                  .animationDuration,
                                              curve:
                                                  FluffyThemes.animationCurve,
                                              child: bubble,
                                            ),
                                          ),
                                        ),
                                        Align(
                                          alignment: ownMessage
                                              ? Alignment.bottomRight
                                              : Alignment.bottomLeft,
                                          child: AnimatedSize(
                                            duration:
                                                FluffyThemes.animationDuration,
                                            curve: FluffyThemes.animationCurve,
                                            child: showReactionPicker
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          4.0,
                                                        ),
                                                    child: Material(
                                                      elevation: 4,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppConfig
                                                                .borderRadius,
                                                          ),
                                                      shadowColor: theme
                                                          .colorScheme
                                                          .surface
                                                          .withAlpha(128),
                                                      child: SingleChildScrollView(
                                                        scrollDirection:
                                                            Axis.horizontal,
                                                        child: Row(
                                                          mainAxisSize: .min,
                                                          children: [
                                                            ...AppConfig.defaultReactions.map(
                                                              (
                                                                emoji,
                                                              ) => IconButton(
                                                                padding:
                                                                    EdgeInsets
                                                                        .zero,
                                                                icon: Center(
                                                                  child: Opacity(
                                                                    opacity:
                                                                        sentReactions.contains(
                                                                          emoji,
                                                                        )
                                                                        ? 0.33
                                                                        : 1,
                                                                    child: Text(
                                                                      emoji,
                                                                      style: const TextStyle(
                                                                        fontSize:
                                                                            20,
                                                                      ),
                                                                      textAlign:
                                                                          TextAlign
                                                                              .center,
                                                                    ),
                                                                  ),
                                                                ),
                                                                onPressed:
                                                                    sentReactions
                                                                        .contains(
                                                                          emoji,
                                                                        )
                                                                    ? null
                                                                    : () {
                                                                        onSelect(
                                                                          event,
                                                                        );
                                                                        event.room.sendReaction(
                                                                          event
                                                                              .eventId,
                                                                          emoji,
                                                                        );
                                                                      },
                                                              ),
                                                            ),
                                                            IconButton(
                                                              icon: const Icon(
                                                                Icons
                                                                    .add_reaction_outlined,
                                                              ),
                                                              tooltip: L10n.of(
                                                                context,
                                                              ).customReaction,
                                                              onPressed: () async {
                                                                final emoji = await showAdaptiveBottomSheet<String>(
                                                                  context:
                                                                      context,
                                                                  builder: (context) => Scaffold(
                                                                    appBar: AppBar(
                                                                      title: Text(
                                                                        L10n.of(
                                                                          context,
                                                                        ).customReaction,
                                                                      ),
                                                                      leading: CloseButton(
                                                                        onPressed: () => Navigator.of(
                                                                          context,
                                                                        ).pop(null),
                                                                      ),
                                                                    ),
                                                                    body: SizedBox(
                                                                      height: double
                                                                          .infinity,
                                                                      child: EmojiPicker(
                                                                        onEmojiSelected:
                                                                            (
                                                                              _,
                                                                              emoji,
                                                                            ) =>
                                                                                Navigator.of(
                                                                                  context,
                                                                                ).pop(
                                                                                  emoji.emoji,
                                                                                ),
                                                                        config: Config(
                                                                          locale: Localizations.localeOf(
                                                                            context,
                                                                          ),
                                                                          emojiViewConfig: const EmojiViewConfig(
                                                                            backgroundColor:
                                                                                Colors.transparent,
                                                                          ),
                                                                          bottomActionBarConfig: const BottomActionBarConfig(
                                                                            enabled:
                                                                                false,
                                                                          ),
                                                                          categoryViewConfig: CategoryViewConfig(
                                                                            initCategory:
                                                                                Category.SMILEYS,
                                                                            backspaceColor:
                                                                                theme.colorScheme.primary,
                                                                            iconColor: theme.colorScheme.primary.withAlpha(
                                                                              128,
                                                                            ),
                                                                            iconColorSelected:
                                                                                theme.colorScheme.primary,
                                                                            indicatorColor:
                                                                                theme.colorScheme.primary,
                                                                            backgroundColor:
                                                                                theme.colorScheme.surface,
                                                                          ),
                                                                          skinToneConfig: SkinToneConfig(
                                                                            dialogBackgroundColor: Color.lerp(
                                                                              theme.colorScheme.surface,
                                                                              theme.colorScheme.primaryContainer,
                                                                              0.75,
                                                                            )!,
                                                                            indicatorColor:
                                                                                theme.colorScheme.onSurface,
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                );
                                                                if (emoji ==
                                                                    null) {
                                                                  return;
                                                                }
                                                                if (sentReactions
                                                                    .contains(
                                                                      emoji,
                                                                    )) {
                                                                  return;
                                                                }
                                                                onSelect(event);

                                                                await event.room
                                                                    .sendReaction(
                                                                      event
                                                                          .eventId,
                                                                      emoji,
                                                                    );
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  );
                },
              ),

              AnimatedSize(
                duration: FluffyThemes.animationDuration,
                curve: FluffyThemes.animationCurve,
                alignment: Alignment.bottomCenter,
                child: !hasReactions
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: EdgeInsetsDirectional.only(
                          top: 1.0,
                          start: ownMessage ? 0 : contentInset,
                          end: ownMessage ? BubbleTail.size : 0,
                        ),
                        child: MessageReactions(event, timeline),
                      ),
              ),
              if (enterThread != null)
                AnimatedSize(
                  duration: FluffyThemes.animationDuration,
                  curve: FluffyThemes.animationCurve,
                  alignment: Alignment.bottomCenter,
                  child: threadChildren.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: EdgeInsetsDirectional.only(
                            top: 2.0,
                            bottom: 8.0,
                            start: ownMessage ? 0 : contentInset,
                            end: ownMessage ? BubbleTail.size : 0,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: FluffyThemes.columnWidth * 1.5,
                            ),
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                foregroundColor:
                                    theme.colorScheme.onSecondaryContainer,
                                backgroundColor:
                                    theme.colorScheme.secondaryContainer,
                              ),
                              onPressed: () => enterThread(event.eventId),
                              icon: const Icon(Icons.message),
                              label: Builder(
                                builder: (context) {
                                  final l10n = L10n.of(context);
                                  final firstChild = threadChildren.first;
                                  var body = firstChild
                                      .calcLocalizedBodyFallback(
                                        MatrixLocals(l10n),
                                      );
                                  // Sender prefix added manually via
                                  // contactsCache.label instead of the SDK's
                                  // withSenderNamePrefix, which falls back to
                                  // a formatted MXID rather than the
                                  // Trustwork contact's real name.
                                  if (firstChild.type == EventTypes.Message &&
                                      Event.textOnlyMessageTypes.contains(
                                        firstChild.messageType,
                                      )) {
                                    final senderName =
                                        firstChild.senderId ==
                                            firstChild.room.client.userID
                                        ? l10n.you
                                        : Matrix.of(context).contactsCache
                                              .label(firstChild.senderId);
                                    body = '$senderName: $body';
                                  }
                                  return Text(
                                    '${l10n.countReplies(threadChildren.length)} | $body',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                ),
              if (displayReadMarker)
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 16.0,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppConfig.borderRadius / 3,
                        ),
                        color: theme.colorScheme.surface.withAlpha(128),
                      ),
                      child: Text(
                        L10n.of(context).readUpToHere,
                        style: TextStyle(
                          fontSize: 12 * AppSettings.fontSizeFactor.value,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
