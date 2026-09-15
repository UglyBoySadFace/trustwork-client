import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Catalogue of Trustwork icons in `assets/icons/`. The snapshot has no
/// vector export, so these are hand-authored single-colour SVGs matching the
/// Figma PNGs. Colour variants (white/blue/navy/black/grey) are a `color`
/// argument on [TwIcon], never separate assets.
abstract final class TwIcons {
  static const backArrow = TwIconData('assets/icons/back_arrow.svg');
  static const settings = TwIconData('assets/icons/settings.svg');
  static const call = TwIconData('assets/icons/call.svg');
  static const search = TwIconData('assets/icons/search.svg');
  static const dotsVertical = TwIconData('assets/icons/dots_vertical.svg');
  static const dotsHorizontal = TwIconData('assets/icons/dots_horizontal.svg');

  /// Filled circle with an X knocked out.
  static const crossCircle = TwIconData('assets/icons/cross_circle.svg');

  /// Speech bubble with a `+` knocked out.
  static const chatStart = TwIconData('assets/icons/chat_start.svg');

  /// The `+` of [chatStart] alone, same viewBox, for two-colour rendering.
  static const chatStartPlus = TwIconData('assets/icons/chat_start_plus.svg');

  /// Speech bubble with text lines knocked out.
  static const chatIco = TwIconData('assets/icons/chat_ico.svg');
  static const microphoneOff = TwIconData('assets/icons/microphone_off.svg');
  static const speaker = TwIconData('assets/icons/speaker.svg');
  static const address = TwIconData('assets/icons/address.svg');
  static const age = TwIconData('assets/icons/age.svg');

  /// Filled circle with an `i` knocked out.
  static const informationCircle = TwIconData(
    'assets/icons/information_circle.svg',
  );
  static const chevronRight = TwIconData('assets/icons/chevron_right.svg');
  static const questionCircle = TwIconData('assets/icons/question_circle.svg');
  static const handsetDecline = TwIconData('assets/icons/handset_decline.svg');
  static const trustworkShield = TwIconData(
    'assets/icons/trustwork_shield.svg',
  );

  /// Avatar placeholder (Figma `🧑‍🚀` glyph, stroked helmet).
  static const astronaut = TwIconData('assets/icons/astronaut.svg');

  /// Figma `single-neutral-question 1`: person with a question mark.
  static const singleNeutralQuestion = TwIconData(
    'assets/icons/single_neutral_question.svg',
  );

  /// Solid shield body of `TW_badge`.
  static const shieldFilled = TwIconData('assets/icons/shield_filled.svg');

  /// The check of `TW_badge` alone, same viewBox as [shieldFilled].
  static const shieldCheck = TwIconData('assets/icons/shield_check.svg');

  /// My Info tab: person inside a ring.
  static const userCircle = TwIconData('assets/icons/user_circle.svg');

  static const List<TwIconData> values = [
    backArrow,
    settings,
    call,
    search,
    dotsVertical,
    dotsHorizontal,
    crossCircle,
    chatStart,
    chatStartPlus,
    chatIco,
    microphoneOff,
    speaker,
    address,
    age,
    informationCircle,
    chevronRight,
    questionCircle,
    handsetDecline,
    trustworkShield,
    astronaut,
    singleNeutralQuestion,
    shieldFilled,
    shieldCheck,
    userCircle,
  ];
}
