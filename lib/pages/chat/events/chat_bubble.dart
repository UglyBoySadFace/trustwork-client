import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'bubble_tail.dart';

/// Who a chat bubble belongs to, which sets its colour (gate L6).
enum BubbleTone {
  /// Sent by the signed-in user: navy.
  own,

  /// From an accepted contact: `INFO_CALL` blue.
  contact,

  /// From anyone else: orange. That is a pending requester, or a group
  /// co-member who isn't one of your contacts.
  unknown;

  bool get incoming => this != own;
}

/// The one rule for [BubbleTone]: [BubbleTone.own] when [senderId] is
/// [ownUserId], [BubbleTone.contact] when the contacts cache knows the
/// sender, otherwise [BubbleTone.unknown].
BubbleTone bubbleToneFor(
  String senderId, {
  required String? ownUserId,
  required ContactsCache contacts,
}) {
  if (senderId == ownUserId) return BubbleTone.own;
  return contacts.isContact(senderId) ? BubbleTone.contact : BubbleTone.unknown;
}

/// A chat bubble as drawn in CHAT_verified / CHAT_unknown (frames
/// 375:2902, 375:2911): [tone] colour, 8px padding and corners, and a
/// [BubbleTail] under the bottom corner on the sender's side, where the
/// corner is square. Without a tail the corner stays round and the tail's
/// slot stays empty, so a group of bubbles lines up.
///
/// [meta] (usually a `BubbleMeta`) goes under [child], aligned to the end.
///
/// Plan 21 renders a request's initial message with
/// `ChatBubble(tone: BubbleTone.unknown, meta: BubbleMeta(...), child: Text(
/// body, style: ChatBubble.textStyle(tokens, color: ...)))`.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.tone,
    required this.child,
    this.meta,
    this.tail = true,
    this.color,
    this.maxContentWidth,
  });

  final BubbleTone tone;
  final Widget child;
  final Widget? meta;
  final bool tail;

  /// Overrides the [tone] colour (the red of a failed own message).
  final Color? color;

  /// Width limit of [child]; defaults to [defaultMaxContentWidth].
  final double? maxContentWidth;

  static const double radius = 8;
  static const double padding = 8;

  /// Gap between the body and the meta row (`itemSpacing` 4).
  static const double contentGap = 4;

  /// Text box width of a full-width bubble at text scale 1.0 (Figma 200,
  /// widened with the WhatsApp-sized text).
  static const double maxTextWidth = 230;

  /// The default `fontSizeFactor`: the chat sizes below are WhatsApp's at
  /// this factor.
  static const double defaultFontSizeFactor = 1.3;

  /// Body text at text scale 1.0: 16 at the default factor, as WhatsApp.
  /// (Figma's `chat` token is 9, too small on a phone.)
  static const double bodyFontSize = 16 / defaultFontSizeFactor;

  /// Vertical gap between two bubbles.
  static const double spacing = 6;

  /// `Dark Orange GRAD` fill opacity on unknown bubbles.
  static const double unknownAlpha = 0.3;

  /// [maxTextWidth], scaled with the chat text by `fontSizeFactor`.
  static double get defaultMaxContentWidth =>
      maxTextWidth * AppSettings.fontSizeFactor.value;

  static BubbleTailSide tailSideFor(BubbleTone tone) =>
      tone == BubbleTone.own ? BubbleTailSide.end : BubbleTailSide.start;

  static Color colorFor(
    BubbleTone tone,
    TrustworkTokens tokens,
    Brightness brightness,
  ) => switch (tone) {
    // There are no light chat frames: own bubbles take the light surface.
    BubbleTone.own =>
      brightness == Brightness.dark ? TrustworkPalette.navy : tokens.white,
    BubbleTone.contact => tokens.infoCall,
    BubbleTone.unknown => unknownColor(tokens),
  };

  /// The CHAT_unknown fill (`Dark Orange GRAD` at 30%) composited over the
  /// dark background's top colour, so bubble and tail are one opaque colour:
  /// #4F2617 (the PNG reads about #51281D). The same in light mode.
  static Color unknownColor(TrustworkTokens tokens) => Color.alphaBlend(
    tokens.orangeGrad.colors.first.withValues(alpha: unknownAlpha),
    TrustworkTokens.dark.bgGrad.colors.first,
  );

  /// Body text colour: white on every bubble except the light own one.
  static Color foregroundFor(
    BubbleTone tone,
    TrustworkTokens tokens,
    Brightness brightness,
  ) => tone == BubbleTone.own && brightness == Brightness.light
      ? tokens.onSurfaceStrong
      : tokens.white;

  /// Time colour: white on incoming bubbles, #636363 on own ones.
  static Color timeColorFor(BubbleTone tone, TrustworkTokens tokens) =>
      tone == BubbleTone.own ? tokens.neutralDark2 : tokens.white;

  /// The `chat` token's font at [bodyFontSize], scaled by `fontSizeFactor`.
  static TextStyle textStyle(TrustworkTokens tokens, {required Color color}) {
    final factor = AppSettings.fontSizeFactor.value;
    return tokens.chat.copyWith(
      color: color,
      fontSize: bodyFontSize * factor,
      height: 1.3,
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final color =
        this.color ?? colorFor(tone, tokens, Theme.of(context).brightness);
    final side = tailSideFor(tone);
    const round = Radius.circular(radius);
    final meta = this.meta;

    final bubble = Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadiusDirectional.only(
          topStart: round,
          topEnd: round,
          bottomStart: tail && side == BubbleTailSide.start
              ? Radius.zero
              : round,
          bottomEnd: tail && side == BubbleTailSide.end ? Radius.zero : round,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxContentWidth ?? defaultMaxContentWidth,
        ),
        child: meta == null ? child : MetaFooter(content: child, meta: meta),
      ),
    );
    final tailSlot = tail
        ? BubbleTail(side: side, color: color)
        : const SizedBox(width: BubbleTail.size);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (side == BubbleTailSide.start) tailSlot,
        Flexible(child: bubble),
        if (side == BubbleTailSide.end) tailSlot,
      ],
    );
  }
}

/// Lays [content] out at its own width and [meta] under it, aligned to the
/// end edge of whichever of the two is wider. A short message therefore gets
/// a hugging bubble, and the time still sits in its bottom corner.
class MetaFooter extends MultiChildRenderObjectWidget {
  MetaFooter({
    super.key,
    required Widget content,
    required Widget meta,
    this.gap = ChatBubble.contentGap,
  }) : super(children: [content, meta]);

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMetaFooter(gap: gap, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderMetaFooter renderObject,
  ) {
    renderObject
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _MetaFooterParentData extends ContainerBoxParentData<RenderBox> {}

/// Render object of [MetaFooter].
class RenderMetaFooter extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MetaFooterParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MetaFooterParentData> {
  RenderMetaFooter({required double gap, required TextDirection textDirection})
    : _gap = gap,
      _textDirection = textDirection;

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _content => firstChild!;
  RenderBox get _meta => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MetaFooterParentData) {
      child.parentData = _MetaFooterParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _content.getMinIntrinsicWidth(double.infinity),
    _meta.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => math.max(
    _content.getMaxIntrinsicWidth(double.infinity),
    _meta.getMaxIntrinsicWidth(double.infinity),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      _content.getMinIntrinsicHeight(width) +
      _gap +
      _meta.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _content.getMaxIntrinsicHeight(width) +
      _gap +
      _meta.getMaxIntrinsicHeight(width);

  Size _layout(BoxConstraints constraints, ChildLayouter layoutChild) {
    final loose = constraints.loosen();
    final content = layoutChild(_content, loose);
    final meta = layoutChild(_meta, loose);
    return constraints.constrain(
      Size(
        math.max(content.width, meta.width),
        content.height + _gap + meta.height,
      ),
    );
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() {
    size = _layout(constraints, ChildLayoutHelper.layoutChild);
    final rtl = _textDirection == TextDirection.rtl;
    final content = _content.size;
    final meta = _meta.size;
    (_content.parentData! as _MetaFooterParentData).offset = Offset(
      rtl ? size.width - content.width : 0,
      0,
    );
    (_meta.parentData! as _MetaFooterParentData).offset = Offset(
      rtl ? 0 : size.width - meta.width,
      content.height + _gap,
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
