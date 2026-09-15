import 'dart:ui';

import 'package:fluffychat/config/trustwork_tokens.dart';

abstract class AppConfig {
  // Const and final configuration values (immutable)
  static const Color primaryColor = TrustworkPalette.motifBlue;
  static const Color primaryColorLight = TrustworkPalette.lightInfoBg;
  static const Color secondaryColor = TrustworkPalette.motifBlue;

  static const Color chatColor = primaryColor;
  static const double messageFontSize = 16.0;
  static const bool allowOtherHomeservers = true;
  static const bool enableRegistration = true;
  static const bool hideTypingUsernames = false;

  static const String inviteLinkPrefix = 'https://matrix.to/#/';
  static const String deepLinkPrefix = 'cz.trustwork://chat/';
  static const String schemePrefix = 'matrix:';
  static const String pushNotificationsChannelId = 'trustwork_push';
  static const String pushNotificationsAppId = 'cz.trustwork.app';
  static const double borderRadius = TrustworkTokens.cardRadius;
  static const double spaceBorderRadius = 11.0;
  static const double columnWidth = 360.0;

  static const String website = 'https://fluffy.chat';
  static const String enablePushTutorial =
      'https://fluffy.chat/faq/#push_without_google_services';
  static const String encryptionTutorial =
      'https://fluffy.chat/faq/#how_to_use_end_to_end_encryption';
  static const String startChatTutorial =
      'https://fluffy.chat/faq/#how_do_i_find_other_users';
  static const String howDoIGetStickersTutorial =
      'https://fluffy.chat/faq/#how_do_i_get_stickers';
  static const String appId = 'cz.trustwork.Trustwork';
  static const String appOpenUrlScheme = 'cz.trustwork';

  static const String sourceCodeUrl =
      'https://github.com/krille-chan/fluffychat';
  static const String supportUrl =
      'https://github.com/krille-chan/fluffychat/issues';
  static const String changelogUrl = 'https://fluffy.chat/en/changelog/';
  static const String donationUrl = 'https://ko-fi.com/krille';

  static const Set<String> defaultReactions = {'👍', '❤️', '😂', '😮', '😢'};

  static final Uri newIssueUrl = Uri(
    scheme: 'https',
    host: 'github.com',
    path: '/krille-chan/fluffychat/issues/new',
  );

  static final Uri homeserverList = Uri(
    scheme: 'https',
    host: 'servers.joinmatrix.org',
    path: 'servers.json',
  );

  static final Uri privacyUrl = Uri(
    scheme: 'https',
    host: 'fluffy.chat',
    path: '/en/privacy',
  );

  static const String trustworkApiBaseUrl = 'https://api.dubjafil.online';
  static const String matrixHomeserver =
      'https://matrix.trustwork.onmatrix.chat';
  static const String trustworkScheme = 'trustwork';

  static const String mainIsolatePortName = 'main_isolate';
  static const String pushIsolatePortName = 'push_isolate';
}
