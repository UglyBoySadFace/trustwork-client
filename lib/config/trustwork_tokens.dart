import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Raw Figma palette (`design/figma/tokens.json`, snapshot
/// `2396788581499375050`). Prefer reading colours through
/// [TrustworkTokens] so light/dark resolve correctly; these constants exist
/// for compile-time contexts such as `AppConfig`.
abstract final class TrustworkPalette {
  static const Color accept = Color(0xFF009C0A); // ACCEPT
  static const Color decline = Color(0xFFEA0000); // DECLINE
  static const Color black = Color(0xFF000000); // Black
  static const Color white = Color(0xFFFFFFFF); // White
  static const Color dmInputBg = Color(0xFF636363); // DM Input BG
  static const Color motifBlue = Color(0xFF3B5CB6); // Dark Motif Blue
  static const Color motifWhite = Color(0xFFF7F8FA); // Dark Motif White
  static const Color darkNavBarBottom = Color(0xFF121C36); // Dark_NavBar:bottom
  static const Color lightNavBarBottom = Color(
    0xFFDFE8FF,
  ); // LIGHT mode/Light_NavBar_bottom
  static const Color infoCall = Color(0xFF3B5CB6); // INFO_CALL
  static const Color infoIconBlue = Color(0xFF3B5CB6); // info_icon_blue
  static const Color neutralDark2 = Color(0xFF636363); // Neutral_Dark2
  static const Color neutralLight = Color(0xFFABABAB); // Neutral_light
  static const Color orange = Color(0xFFED5700); // Orange
  static const Color red = Color(0xFFED0000); // Red
  static const Color lightInfoBg = Color(0xFFBCCEFF); // LIGHT mode/Light:infoBG

  /// Navy used for text/icons by the `LIGHTApp_*` components. Not a named
  /// style: inferred from raw fills (`#0B1121`) in the light screens and
  /// `assets-components--testing-light.md`. Also the `TOP_darkening` fill.
  static const Color navy = Color(0xFF0B1121);

  /// Setting Switches off-track. Raw fill only (`#3E3C3C`) in
  /// `assets-components--setting-switches.md`.
  static const Color switchOffTrack = Color(0xFF3E3C3C);
}

@immutable
class TrustworkTokens extends ThemeExtension<TrustworkTokens> {
  // FILL
  final Color accept;
  final Color decline;
  final Color black;
  final Color white;
  final Color dmInputBg;
  final Color motifBlue;
  final Color motifWhite;

  /// Dark: `Dark_NavBar:bottom`. Light: `LIGHT mode/Light_NavBar_bottom`.
  final Color navBarBottom;

  /// Dark: `Decline_window_fill`. Light: `LIGHT mode/Light:DECLINE_info`.
  final Color declineWindowFill;

  /// `stroke_decline_window` (used unchanged by the light screens).
  final Color declineWindowStroke;
  final Color infoCall;

  /// Dark: `info_window`. Light: `LIGHT mode/Light:infoBG`.
  final Color infoWindow;
  final Color infoIconBlue;
  final Color neutralDark2;
  final Color neutralLight;
  final Color orange;

  /// `Red`: the voice-recording pause and resume controls.
  final Color red;

  /// Primary foreground. Dark: `Dark Motif White`. Light: navy `#0B1121`
  /// (inferred from raw fills, see [TrustworkPalette.navy]).
  final Color onSurfaceStrong;

  /// Setting Switches off-track (raw `#3E3C3C`).
  final Color switchOffTrack;

  /// Dark: `BG_Grad_DarkBlue`. Light: `LIGHT mode/LightApp_BG_Grad`.
  final LinearGradient bgGrad;

  /// `Dark Orange GRAD` (used unchanged by the light screens).
  final LinearGradient orangeGrad;

  /// `Unknown Caller home Orange GRAD`.
  final LinearGradient unknownCallerGrad;

  /// Dark: `TOP_darkening` (`#0B1121`, raw). Light: `TOP_lightening`.
  final Color topFade;

  // TEXT
  /// `Btn_names_TXT`.
  final TextStyle btnNamesTxt;

  /// `chat`: chat bubble body text.
  final TextStyle chat;

  /// `Caller/Calle_name`.
  final TextStyle callerName;

  /// `Name_contact/chat/phone_list`.
  final TextStyle nameList;

  /// `Typo—Heads`.
  final TextStyle heads;

  /// `Typo—txts`.
  final TextStyle txts;

  /// `UI - 16 Medium`.
  final TextStyle ui16Medium;

  /// `Body/Regular`. SF Pro can't be bundled: family left null so the
  /// platform default applies.
  final TextStyle bodyRegular;

  // RADIUS
  final double radiusPill;

  /// Card corner radius (SHARE_section / info_window). The snapshot has no
  /// numeric cornerRadius; estimated from `assets-components--share-section.png`.
  final double radiusCard;

  const TrustworkTokens({
    required this.accept,
    required this.decline,
    required this.black,
    required this.white,
    required this.dmInputBg,
    required this.motifBlue,
    required this.motifWhite,
    required this.navBarBottom,
    required this.declineWindowFill,
    required this.declineWindowStroke,
    required this.infoCall,
    required this.infoWindow,
    required this.infoIconBlue,
    required this.neutralDark2,
    required this.neutralLight,
    required this.orange,
    required this.red,
    required this.onSurfaceStrong,
    required this.switchOffTrack,
    required this.bgGrad,
    required this.orangeGrad,
    required this.unknownCallerGrad,
    required this.topFade,
    required this.btnNamesTxt,
    required this.chat,
    required this.callerName,
    required this.nameList,
    required this.heads,
    required this.txts,
    required this.ui16Medium,
    required this.bodyRegular,
    required this.radiusPill,
    required this.radiusCard,
  });

  static const String fontFamily = 'PlusJakartaSans';
  static const String uiFontFamily = 'Inter';

  static const double pillRadius = 999;
  static const double cardRadius = 15;

  /// Converts a Figma `gradientHandlePositions` entry (0..1 frame space,
  /// y down) to a Flutter [Alignment] (-1..1).
  @visibleForTesting
  static Alignment figmaHandleToAlignment(double x, double y) =>
      Alignment(x * 2 - 1, y * 2 - 1);

  static LinearGradient _figmaLinearGradient({
    required List<(double, double)> handles,
    required List<Color> colors,
    required List<double> stops,
  }) => LinearGradient(
    begin: figmaHandleToAlignment(handles.first.$1, handles.first.$2),
    end: figmaHandleToAlignment(handles[1].$1, handles[1].$2),
    colors: colors,
    stops: stops,
  );

  static TextStyle _text(
    double size,
    double lineHeightPx,
    FontWeight weight, {
    String? family = fontFamily,
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: lineHeightPx / size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
  );

  static final LinearGradient _orangeGrad = _figmaLinearGradient(
    handles: const [
      (0.268041216651403, 7.036795562909148e-09),
      (1.0000000317043705, 0.8455882459023429),
    ],
    colors: const [
      Color.from(
        alpha: 1,
        red: 0.9310584664344788,
        green: 0.34138810634613037,
        blue: 0,
      ),
      Color.from(
        alpha: 1,
        red: 0.929411768913269,
        green: 0.18431372940540314,
        blue: 0,
      ),
    ],
    stops: const [0, 1],
  );

  static final LinearGradient _unknownCallerGrad = _figmaLinearGradient(
    handles: const [
      (0.268041216651403, 7.036795562909148e-09),
      (1.0000000317043705, 0.8455882459023429),
    ],
    colors: const [
      Color.from(
        alpha: 1,
        red: 0.9302351474761963,
        green: 0.4630661904811859,
        blue: 0.27907055616378784,
      ),
      Color.from(
        alpha: 1,
        red: 0.9300000071525574,
        green: 0.3335443139076233,
        blue: 0.1860000044107437,
      ),
    ],
    stops: const [0.5, 1],
  );

  static final TextStyle _btnNamesTxt = _text(
    9,
    11.34000015258789,
    FontWeight.w500,
    letterSpacing: 0.18,
  );
  static final TextStyle _chat = _text(
    9,
    12,
    FontWeight.w500,
    letterSpacing: 0.18,
  );
  static final TextStyle _callerName = _text(
    24,
    30.239999771118164,
    FontWeight.w700,
  );
  static final TextStyle _nameList = _text(
    11,
    13.859999656677246,
    FontWeight.w600,
    letterSpacing: 0.22,
  );
  static final TextStyle _heads = _text(16, 20.15999984741211, FontWeight.w700);
  static final TextStyle _txts = _text(37, 46.619998931884766, FontWeight.w700);
  static final TextStyle _ui16Medium = _text(
    16,
    19.363636016845703,
    FontWeight.w500,
    family: uiFontFamily,
  );
  static final TextStyle _bodyRegular = _text(
    17,
    22,
    FontWeight.w400,
    family: null,
    letterSpacing: -0.4300000071525574,
  );

  static final TrustworkTokens dark = TrustworkTokens(
    accept: TrustworkPalette.accept,
    decline: TrustworkPalette.decline,
    black: TrustworkPalette.black,
    white: TrustworkPalette.white,
    dmInputBg: TrustworkPalette.dmInputBg,
    motifBlue: TrustworkPalette.motifBlue,
    motifWhite: TrustworkPalette.motifWhite,
    navBarBottom: TrustworkPalette.darkNavBarBottom,
    declineWindowFill: TrustworkPalette.decline.withValues(alpha: 0.15),
    declineWindowStroke: TrustworkPalette.decline.withValues(alpha: 0.50),
    infoCall: TrustworkPalette.infoCall,
    infoWindow: TrustworkPalette.motifBlue.withValues(alpha: 0.15),
    infoIconBlue: TrustworkPalette.infoIconBlue,
    neutralDark2: TrustworkPalette.neutralDark2,
    neutralLight: TrustworkPalette.neutralLight,
    orange: TrustworkPalette.orange,
    red: TrustworkPalette.red,
    onSurfaceStrong: TrustworkPalette.motifWhite,
    switchOffTrack: TrustworkPalette.switchOffTrack,
    bgGrad: _figmaLinearGradient(
      handles: const [
        (0.820512810249038, 0.08412320796200794),
        (0.13589741497989305, 0.8992890786317798),
      ],
      colors: const [
        Color.from(
          alpha: 1,
          red: 0.04313725605607033,
          green: 0.06666667014360428,
          blue: 0.12941177189350128,
        ),
        Color.from(
          alpha: 1,
          red: 0.07058823853731155,
          green: 0.10980392247438431,
          blue: 0.21176470816135406,
        ),
        Color.from(
          alpha: 1,
          red: 0.04313725605607033,
          green: 0.06666667014360428,
          blue: 0.12941177189350128,
        ),
      ],
      stops: const [0, 0.625, 1],
    ),
    orangeGrad: _orangeGrad,
    unknownCallerGrad: _unknownCallerGrad,
    // TOP_darkening has no named style; raw fill #0B1121.
    topFade: TrustworkPalette.navy,
    btnNamesTxt: _btnNamesTxt,
    chat: _chat,
    callerName: _callerName,
    nameList: _nameList,
    heads: _heads,
    txts: _txts,
    ui16Medium: _ui16Medium,
    bodyRegular: _bodyRegular,
    radiusPill: pillRadius,
    radiusCard: cardRadius,
  );

  static final TrustworkTokens light = dark.copyWith(
    navBarBottom: TrustworkPalette.lightNavBarBottom,
    declineWindowFill: const Color(0xFFFF0000).withValues(alpha: 0.35),
    infoWindow: TrustworkPalette.lightInfoBg,
    // Inferred from raw fills in the light screens (no named light style).
    onSurfaceStrong: TrustworkPalette.navy,
    bgGrad: _figmaLinearGradient(
      handles: const [
        (0.820512786129677, 0.08412320248344965),
        (0.40330789274532197, 0.928403709442096),
      ],
      colors: const [
        Color.from(
          alpha: 1,
          red: 0.7882353067398071,
          green: 0.8470588326454163,
          blue: 1,
        ),
        Color.from(
          alpha: 1,
          red: 0.8899999856948853,
          green: 0.9205555319786072,
          blue: 1,
        ),
        Color.from(
          alpha: 1,
          red: 0.7882353067398071,
          green: 0.8470588326454163,
          blue: 1,
        ),
      ],
      stops: const [0, 0.625, 0.8605769276618958],
    ),
    topFade: TrustworkPalette.lightNavBarBottom,
  );

  static TrustworkTokens of(BuildContext context) =>
      Theme.of(context).extension<TrustworkTokens>()!;

  @override
  TrustworkTokens copyWith({
    Color? accept,
    Color? decline,
    Color? black,
    Color? white,
    Color? dmInputBg,
    Color? motifBlue,
    Color? motifWhite,
    Color? navBarBottom,
    Color? declineWindowFill,
    Color? declineWindowStroke,
    Color? infoCall,
    Color? infoWindow,
    Color? infoIconBlue,
    Color? neutralDark2,
    Color? neutralLight,
    Color? orange,
    Color? red,
    Color? onSurfaceStrong,
    Color? switchOffTrack,
    LinearGradient? bgGrad,
    LinearGradient? orangeGrad,
    LinearGradient? unknownCallerGrad,
    Color? topFade,
    TextStyle? btnNamesTxt,
    TextStyle? chat,
    TextStyle? callerName,
    TextStyle? nameList,
    TextStyle? heads,
    TextStyle? txts,
    TextStyle? ui16Medium,
    TextStyle? bodyRegular,
    double? radiusPill,
    double? radiusCard,
  }) => TrustworkTokens(
    accept: accept ?? this.accept,
    decline: decline ?? this.decline,
    black: black ?? this.black,
    white: white ?? this.white,
    dmInputBg: dmInputBg ?? this.dmInputBg,
    motifBlue: motifBlue ?? this.motifBlue,
    motifWhite: motifWhite ?? this.motifWhite,
    navBarBottom: navBarBottom ?? this.navBarBottom,
    declineWindowFill: declineWindowFill ?? this.declineWindowFill,
    declineWindowStroke: declineWindowStroke ?? this.declineWindowStroke,
    infoCall: infoCall ?? this.infoCall,
    infoWindow: infoWindow ?? this.infoWindow,
    infoIconBlue: infoIconBlue ?? this.infoIconBlue,
    neutralDark2: neutralDark2 ?? this.neutralDark2,
    neutralLight: neutralLight ?? this.neutralLight,
    orange: orange ?? this.orange,
    red: red ?? this.red,
    onSurfaceStrong: onSurfaceStrong ?? this.onSurfaceStrong,
    switchOffTrack: switchOffTrack ?? this.switchOffTrack,
    bgGrad: bgGrad ?? this.bgGrad,
    orangeGrad: orangeGrad ?? this.orangeGrad,
    unknownCallerGrad: unknownCallerGrad ?? this.unknownCallerGrad,
    topFade: topFade ?? this.topFade,
    btnNamesTxt: btnNamesTxt ?? this.btnNamesTxt,
    chat: chat ?? this.chat,
    callerName: callerName ?? this.callerName,
    nameList: nameList ?? this.nameList,
    heads: heads ?? this.heads,
    txts: txts ?? this.txts,
    ui16Medium: ui16Medium ?? this.ui16Medium,
    bodyRegular: bodyRegular ?? this.bodyRegular,
    radiusPill: radiusPill ?? this.radiusPill,
    radiusCard: radiusCard ?? this.radiusCard,
  );

  @override
  TrustworkTokens lerp(TrustworkTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    LinearGradient g(LinearGradient a, LinearGradient b) =>
        LinearGradient.lerp(a, b, t)!;
    TextStyle s(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    double d(double a, double b) => lerpDouble(a, b, t)!;
    return TrustworkTokens(
      accept: c(accept, other.accept),
      decline: c(decline, other.decline),
      black: c(black, other.black),
      white: c(white, other.white),
      dmInputBg: c(dmInputBg, other.dmInputBg),
      motifBlue: c(motifBlue, other.motifBlue),
      motifWhite: c(motifWhite, other.motifWhite),
      navBarBottom: c(navBarBottom, other.navBarBottom),
      declineWindowFill: c(declineWindowFill, other.declineWindowFill),
      declineWindowStroke: c(declineWindowStroke, other.declineWindowStroke),
      infoCall: c(infoCall, other.infoCall),
      infoWindow: c(infoWindow, other.infoWindow),
      infoIconBlue: c(infoIconBlue, other.infoIconBlue),
      neutralDark2: c(neutralDark2, other.neutralDark2),
      neutralLight: c(neutralLight, other.neutralLight),
      orange: c(orange, other.orange),
      red: c(red, other.red),
      onSurfaceStrong: c(onSurfaceStrong, other.onSurfaceStrong),
      switchOffTrack: c(switchOffTrack, other.switchOffTrack),
      bgGrad: g(bgGrad, other.bgGrad),
      orangeGrad: g(orangeGrad, other.orangeGrad),
      unknownCallerGrad: g(unknownCallerGrad, other.unknownCallerGrad),
      topFade: c(topFade, other.topFade),
      btnNamesTxt: s(btnNamesTxt, other.btnNamesTxt),
      chat: s(chat, other.chat),
      callerName: s(callerName, other.callerName),
      nameList: s(nameList, other.nameList),
      heads: s(heads, other.heads),
      txts: s(txts, other.txts),
      ui16Medium: s(ui16Medium, other.ui16Medium),
      bodyRegular: s(bodyRegular, other.bodyRegular),
      radiusPill: d(radiusPill, other.radiusPill),
      radiusCard: d(radiusCard, other.radiusCard),
    );
  }
}
