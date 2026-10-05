import 'dart:math';

import 'package:flutter/material.dart';

import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/utils/file_description.dart';
import 'package:fluffychat/utils/url_launcher.dart';
import 'package:fluffychat/widgets/mxc_image.dart';
import '../../../widgets/blur_hash.dart';
import 'chat_bubble.dart';

class ImageBubble extends StatelessWidget {
  final Event event;
  final bool tapToView;
  final BoxFit fit;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? linkColor;
  final bool thumbnailOnly;
  final bool animated;
  final double width;
  final double height;
  final void Function()? onTap;
  final BorderRadius? borderRadius;
  final Timeline? timeline;

  const ImageBubble(
    this.event, {
    this.tapToView = true,
    this.backgroundColor,
    this.fit = BoxFit.contain,
    this.thumbnailOnly = true,
    this.width = 400,
    this.height = 300,
    this.animated = false,
    this.onTap,
    this.borderRadius,
    this.timeline,
    this.textColor,
    this.linkColor,
    super.key,
  });

  Widget _buildPlaceholder(BuildContext context) {
    final blurHashString =
        event.infoMap.tryGet<String>('xyz.amorgan.blurhash') ??
        'LEHV6nWB2yk8pyo0adR*.7kCMdnj';
    return SizedBox(
      width: width,
      height: height,
      child: BlurHash(
        blurhash: blurHashString,
        width: width,
        height: height,
        fit: fit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final fileDescription = event.fileDescription;
    final textColor = this.textColor;

    // With a caption the image sits in a chat bubble, 8px in from its edge
    // (CHAT_verified-6): square corners, the bubble's inner radius, and no
    // outline.
    final inBubble = fileDescription != null;
    final borderRadius = inBubble
        ? BorderRadius.zero
        : this.borderRadius ?? BorderRadius.circular(AppConfig.borderRadius);

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ChatBubble.contentGap,
      children: [
        Material(
          color: Colors.transparent,
          clipBehavior: Clip.hardEdge,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: inBubble || event.messageType == MessageTypes.Sticker
                ? BorderSide.none
                : BorderSide(color: theme.dividerColor),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Hero(
              tag: event.eventId,
              child: MxcImage(
                event: event,
                width: width,
                height: height,
                fit: fit,
                animated: animated,
                isThumbnail: thumbnailOnly,
                placeholder: event.messageType == MessageTypes.Sticker
                    ? null
                    : _buildPlaceholder,
              ),
            ),
          ),
        ),
        if (fileDescription != null && textColor != null)
          // The caption wraps at the bubble's text width (200 in Figma),
          // not at the image's.
          SizedBox(
            width: min(width, ChatBubble.defaultMaxContentWidth),
            child: Builder(
              builder: (context) {
                final style = ChatBubble.textStyle(
                  TrustworkTokens.of(context),
                  color: textColor,
                );
                return Linkify(
                  text: fileDescription,
                  textScaleFactor: MediaQuery.textScalerOf(context).scale(1),
                  style: style,
                  options: const LinkifyOptions(humanize: false),
                  linkStyle: style.copyWith(
                    color: linkColor ?? textColor,
                    decoration: TextDecoration.underline,
                    decorationColor: linkColor ?? textColor,
                  ),
                  onOpen: (url) => UrlLauncher(context, url.url).launchUrl(),
                );
              },
            ),
          ),
      ],
    );
  }
}
