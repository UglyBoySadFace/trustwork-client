import 'package:flutter/material.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/events/chat_bubble.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';

/// The typing bubble (CHAT_verified 375:2907): an incoming bubble with a
/// tail holding "●●●", in the tone of whoever is typing (blue for a
/// contact, orange otherwise). Groups keep the typers' avatars beside it.
class TypingIndicators extends StatelessWidget {
  final ChatController controller;
  const TypingIndicators(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    const avatarSize = Avatar.defaultSize / 2;

    return StreamBuilder<Object>(
      stream: controller.room.client.onSync.stream.where(
        (syncUpdate) =>
            syncUpdate.rooms?.join?[controller.room.id]?.ephemeral?.any(
              (ephemeral) => ephemeral.type == 'm.typing',
            ) ??
            false,
      ),
      builder: (context, _) {
        final matrix = Matrix.of(context);
        final typingUsers = controller.room.typingUsers
          ..removeWhere((u) => u.stateKey == matrix.client.userID);
        final showAvatars = !controller.room.isDirectChat;

        return Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: FluffyThemes.maxTimelineWidth,
            ),
            child: AnimatedSize(
              duration: FluffyThemes.animationDuration,
              curve: FluffyThemes.animationCurve,
              alignment: AlignmentDirectional.topStart,
              clipBehavior: Clip.hardEdge,
              child: typingUsers.isEmpty
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: ChatBubble.spacing / 2,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (showAvatars)
                            Container(
                              alignment: Alignment.center,
                              height: avatarSize,
                              width: Avatar.defaultSize,
                              child: Stack(
                                children: [
                                  Avatar(
                                    size: avatarSize,
                                    mxContent: typingUsers.first.avatarUrl,
                                    name: matrix.contactsCache.label(
                                      typingUsers.first.id,
                                    ),
                                  ),
                                  if (typingUsers.length == 2)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 16),
                                      child: Avatar(
                                        size: avatarSize,
                                        mxContent: typingUsers.last.avatarUrl,
                                        name: matrix.contactsCache.label(
                                          typingUsers.last.id,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          Flexible(
                            child: ChatBubble(
                              tone: bubbleToneFor(
                                typingUsers.first.id,
                                ownUserId: matrix.client.userID,
                                contacts: matrix.contactsCache,
                              ),
                              child: const TypingDots(),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// "●●●" in `Btn_names_TXT` white (9/500, scaled by `fontSizeFactor`). One
/// dot at a time lifts a little; at rest all three sit on the baseline as in
/// the design.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  /// One step per dot plus a rest step.
  static const Duration stepDuration = Duration(milliseconds: 300);
  static const int steps = 4;
  static const double lift = 1.5;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: TypingDots.stepDuration * TypingDots.steps,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final factor = AppSettings.fontSizeFactor.value;
    final style = tokens.btnNamesTxt.copyWith(
      color: tokens.white,
      fontSize: tokens.btnNamesTxt.fontSize! * factor,
      letterSpacing: tokens.btnNamesTxt.letterSpacing! * factor,
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final step = (_controller.value * TypingDots.steps).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i < TypingDots.steps; i++)
              Transform.translate(
                offset: Offset(0, step == i ? -TypingDots.lift * factor : 0),
                child: Text('●', style: style),
              ),
          ],
        );
      },
    );
  }
}
