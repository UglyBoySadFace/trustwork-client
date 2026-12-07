import 'package:fluffychat/widgets/trustwork/tw_icon.dart';

/// Catalogue of Trustwork icons in `assets/icons/`. The first snapshot had no
/// vector export, so most are hand-authored single-colour SVGs matching the
/// Figma PNGs; the chat and indicator icons (from [add] on) are real vectors
/// exported from snapshot 2402360978890137503 (`design/figma/assets/`) at
/// their design size. Colour variants (white/blue/navy/black/grey) are a
/// `color` argument on [TwIcon], never separate assets.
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

  /// Composer "+" (18px), Figma 405:2536.
  static const add = TwIconData('assets/icons/add.svg');

  /// Composer and attach-tray camera (18px), Figma 405:2542.
  static const camera = TwIconData('assets/icons/camera.svg');

  /// Composer mic and attach-tray voice (18px), Figma 405:2547.
  static const microphone = TwIconData('assets/icons/microphone.svg');

  /// Attach-tray gallery (18px), Figma 405:2696.
  static const pictureDoubleLandscape = TwIconData(
    'assets/icons/picture_double_landscape.svg',
  );

  /// Attach-tray document (18px), Figma 405:2737.
  static const commonFileText = TwIconData('assets/icons/common_file_text.svg');

  /// Attach-tray location, poll, video and file pills (CHAT_verified-3,
  /// 405:2498). Hand-authored 18px line icons in the style of the exported
  /// tray icons: the snapshot has no vector export for them.
  static const locationPin = TwIconData('assets/icons/location_pin.svg');
  static const pollBars = TwIconData('assets/icons/poll_bars.svg');
  static const videoCamera = TwIconData('assets/icons/video_camera.svg');
  static const paperclip = TwIconData('assets/icons/paperclip.svg');

  /// Read ticks in outgoing bubbles, Figma 405:2514. 6×6 in the design and
  /// only drawn at 6–8px.
  static const checkDouble = TwIconData('assets/icons/check_double.svg');

  /// Send glyph (23×22 viewBox), white on a 28px motifBlue circle,
  /// Figma 405:2365.
  static const sendArrow = TwIconData('assets/icons/send_arrow.svg');

  /// `arrows` page indicator, current-page arrow (12px), Figma 375:2340.
  static const brushArrow = TwIconData('assets/icons/brush_arrow.svg');

  /// Recording delete (24px), Figma `bin-1 1` 456:2638.
  static const bin = TwIconData('assets/icons/bin.svg');

  /// Recording pause (28px): ring with two bars, Figma `button-pause 1`
  /// 456:2634. Its resume counterpart is [microphone].
  static const pauseCircle = TwIconData('assets/icons/pause_circle.svg');

  /// Business switch (`fluent-mdl2:switch-user`): person with two arrows.
  /// From Iconify, as the business frames (1585:25905, 1630:26326) use it.
  static const switchUser = TwIconData('assets/icons/switch_user.svg');

  /// "Add a new user" / "Add user" (`ph:user-circle-plus-light`, 1594:24944).
  static const userCirclePlus = TwIconData('assets/icons/user_circle_plus.svg');

  /// Business row subtitle (`coolicons:briefcase`, 1745:6051), stroked.
  static const briefcase = TwIconData('assets/icons/briefcase.svg');

  /// "Add logo" tile of the business creation (`lucide:image-plus`,
  /// 1703:26466), stroked.
  static const imagePlus = TwIconData('assets/icons/image_plus.svg');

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
    add,
    camera,
    microphone,
    pictureDoubleLandscape,
    commonFileText,
    locationPin,
    pollBars,
    videoCamera,
    paperclip,
    checkDouble,
    sendArrow,
    brushArrow,
    bin,
    pauseCircle,
    switchUser,
    userCirclePlus,
    briefcase,
    imagePlus,
  ];
}
