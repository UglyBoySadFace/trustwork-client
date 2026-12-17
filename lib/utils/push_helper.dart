import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:collection/collection.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart' as fci;
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_shortcuts_new/flutter_shortcuts_new.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/utils/accept_contact_request.dart';
import 'package:fluffychat/utils/client_download_content_extension.dart';
import 'package:fluffychat/utils/client_manager.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/notification_background_handler.dart';
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/utils/ringer_vibration.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_events.dart';

const notificationAvatarDimension = 128;

/// True when the app is currently visible to the user. When true we skip the
/// callkit incoming UI — the in-app dialer overlay is enough, and showing
/// both means the user sees two answer/decline UIs and the heads-up
/// notification can linger after the in-app overlay accepts the call.
bool _isAppInForeground() {
  final state = WidgetsBinding.instance.lifecycleState;
  return state == AppLifecycleState.resumed;
}

Future<void> pushHelper(
  PushNotification notification, {
  Client? client,
  L10n? l10n,
  String? activeRoomId,
  required FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
  bool useNotificationActions = true,
}) async {
  // Always show callkit for call invites from the push payload directly. This
  // avoids racing the homeserver fetch in _tryPushHelper, which can either
  // throw (→ generic "messages waiting" fallback) or return null (→ silently
  // dropped invite). The payload already carries call_id and sender display
  // name, which is everything callkit needs.
  if (notification.type == 'm.call.invite' && PlatformInfos.isMobile) {
    if (_isAppInForeground()) {
      Logs().i('Skipping callkit (push fast-path): app is in foreground, in-app dialer will handle it');
    } else {
      try {
        // Sync on, or a caller who hangs up keeps ringing here until the
        // timeout (no push tells about a hangup).
        client?.backgroundSync = true;
        await _showCallkitIncomingFromPush(notification, client);
      } catch (e, s) {
        Logs().e('Failed to show callkit from push payload', e, s);
      }
    }
    // For an invite there is nothing else to do: we don't want to fetch the
    // event, show a "messages waiting" notification, or run cleanup logic.
    return;
  }

  try {
    await _tryPushHelper(
      notification,
      client: client,
      l10n: l10n,
      activeRoomId: activeRoomId,
      flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
      useNotificationActions: useNotificationActions,
    );
  } catch (e, s) {
    Logs().e('Push Helper has crashed! Writing into temporary file', e, s);

    l10n ??= await lookupL10n(PlatformDispatcher.instance.locale);
    await flutterLocalNotificationsPlugin.show(
      id: notification.roomId?.hashCode ?? 0,
      title: l10n.newMessageInFluffyChat,
      body: l10n.openAppToReadMessages,
      notificationDetails: NotificationDetails(
        iOS: const DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          AppConfig.pushNotificationsChannelId,
          l10n.incomingMessages,
          number: notification.counts?.unread,
          ticker: l10n.unreadChatsInApp(
            AppSettings.applicationName.value,
            (notification.counts?.unread ?? 0).toString(),
          ),
          importance: Importance.high,
          priority: Priority.max,
          shortcutId: notification.roomId,
        ),
      ),
    );
    rethrow;
  }
}

/// Builds the callkit incoming-call parameters. Shared by the push fast-path
/// and the fetched-event fallback so the two ringing UIs stay identical.
fci.CallKitParams _trustworkCallKitParams({
  required String callId,
  required String callerName,
}) => fci.CallKitParams(
  id: callId,
  nameCaller: callerName,
  appName: 'Trustwork',
  type: 0,
  duration: 60000,
  android: const fci.AndroidParams(
    isCustomNotification: false,
    isShowLogo: false,
    // Bundled at res/raw/ringtone_default.ogg. Avoids the SecurityException
    // path that fires when the user has set a private file as their
    // system default ringtone (the package can't read it).
    ringtonePath: 'ringtone_default',
    backgroundColor: '#0a1931',
  ),
  ios: const fci.IOSParams(
    handleType: 'generic',
    supportsVideo: true,
    ringtonePath: 'system_ringtone_default',
  ),
);

Future<void> _showCallkitIncomingFromPush(
  PushNotification notification,
  Client? client,
) async {
  final callId =
      (notification.content?['call_id'] as String?) ??
      notification.eventId ??
      'unknown_call';
  final sender = notification.sender;
  final callerName = sender == null
      ? 'Trustwork'
      : await incomingCallerName(
          sender,
          room: client?.getRoomById(notification.roomId ?? ''),
          contactsCache: ContactsCache()
            ..loadFromStore(await AppSettings.init()),
        );
  await FlutterCallkitIncoming.showCallkitIncoming(
    _trustworkCallKitParams(callId: callId, callerName: callerName),
  );
  unawaited(RingerVibration.start());
}

/// What the phone's incoming-call screen calls the caller [mxid]: my
/// contact's name, else the name on the contact request they ring with
/// ("Name (Company)" for a business), else their Trustwork number. Matrix
/// profiles are blank, so the push itself only has the raw Matrix ID.
///
/// The request is asked from the middleware when [room] doesn't have it yet;
/// ringing doesn't wait for a slow answer.
@visibleForTesting
Future<String> incomingCallerName(
  String mxid, {
  required Room? room,
  required ContactsCache contactsCache,
  Future<Iterable<IncomingContactRequest>> Function()? loadRequests,
  Duration timeout = const Duration(seconds: 2),
}) async {
  if (contactsCache.isContact(mxid)) return contactsCache.label(mxid);
  String named(String name, String? company) =>
      company == null ? name : '$name ($company)';
  final card = room == null ? null : latestContactRequestEvent(room);
  if (card != null && card.senderId == mxid) {
    final name = trustworkEventSender(card, contactsCache);
    return named(name, contactRequestBusiness(card)?.name);
  }
  try {
    final requests =
        await (loadRequests ??
                TrustworkApiService.instance.getIncomingContactRequests)()
            .timeout(timeout);
    final request = requests
        .where((r) => r.requester.matrixUserId == mxid)
        .firstOrNull;
    if (request != null && request.requester.displayName.isNotEmpty) {
      return named(request.requester.displayName, request.business?.name);
    }
  } catch (e) {
    Logs().w('[Push] looking up the caller $mxid failed: $e');
  }
  return visibleName(mxid, contactsCache);
}

Future<void> _tryPushHelper(
  PushNotification notification, {
  Client? client,
  L10n? l10n,
  String? activeRoomId,
  required FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
  bool useNotificationActions = true,
}) async {
  final isBackgroundMessage = client == null;
  Logs().v(
    'Push helper has been started (background=$isBackgroundMessage).',
    notification.toJson(),
  );

  if (notification.roomId != null &&
      activeRoomId == notification.roomId &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
    Logs().v('Room is in foreground. Stop push helper here.');
    return;
  }

  client ??= (await ClientManager.getClients(
    initialize: false,
    store: await AppSettings.init(),
  )).first;
  final event = await client.getEventByPushNotification(
    notification,
    storeInDatabase: false,
  );

  if (event == null) {
    Logs().v('Notification is a clearing indicator.');
    if (notification.counts?.unread == null ||
        notification.counts?.unread == 0) {
      await flutterLocalNotificationsPlugin.cancelAll();
    } else {
      // Make sure client is fully loaded and synced before dismiss notifications:
      await client.roomsLoading;
      await client.oneShotSync();
      final activeNotifications = await flutterLocalNotificationsPlugin
          .getActiveNotifications();
      for (final activeNotification in activeNotifications) {
        final room = client.rooms.singleWhereOrNull(
          (room) => room.id.hashCode == activeNotification.id,
        );
        if (room == null || !room.isUnreadOrInvited) {
          flutterLocalNotificationsPlugin.cancel(id: activeNotification.id!);
        }
      }
    }
    return;
  }
  Logs().v('Push helper got notification event of type ${event.type}.');

  if (isSilentEvent(event, client.userID)) {
    Logs().v('Nothing to tell this user about the ${event.type}, skipping.');
    return;
  }

  // Middleware-sourced names for callers/senders — Matrix profiles are blank.
  final store = await AppSettings.init();
  final contactsCache = ContactsCache()..loadFromStore(store);

  if (event.type.startsWith('m.call')) {
    // make sure bg sync is on (needed to update hold, unhold events)
    // prevent over write from app life cycle change
    client.backgroundSync = true;
  }

  if (event.type == EventTypes.CallHangup) {
    client.backgroundSync = false;
    if (PlatformInfos.isMobile) {
      final callId = event.content['call_id'] as String?;
      if (callId != null) {
        await FlutterCallkitIncoming.endCall(callId);
      }
      unawaited(RingerVibration.stop());
    }
  }

  // Call invite reaches here when the FCM payload didn't carry the `type`
  // field (e.g. `event_id_only` push format), so the top-level fast-path in
  // pushHelper couldn't fire. Show callkit now using the fetched event.
  if (event.type == EventTypes.CallInvite && PlatformInfos.isMobile) {
    if (_isAppInForeground()) {
      Logs().i('Skipping callkit (event fallback): app is in foreground, in-app dialer will handle it');
      return;
    }
    final callId = (event.content['call_id'] as String?) ?? event.eventId;
    final callerName = await incomingCallerName(
      event.senderId,
      room: event.room,
      contactsCache: contactsCache,
    );
    await FlutterCallkitIncoming.showCallkitIncoming(
      _trustworkCallKitParams(callId: callId, callerName: callerName),
    );
    unawaited(RingerVibration.start());
    return;
  }

  // Any other m.call.* event (hangup already handled above, or
  // sdp_stream_metadata_changed) — nothing to display.
  if (event.type.startsWith('m.call') ||
      event.type == 'org.matrix.call.sdp_stream_metadata_changed') {
    Logs().v('Push message was for a call, but not call invite.');
    return;
  }

  l10n ??= await L10n.delegate.load(PlatformDispatcher.instance.locale);
  final matrixLocals = MatrixLocals(l10n);

  if (event.type == contactAcceptedEventType &&
      !contactsCache.isContact(event.senderId)) {
    // They became a contact just now; their name may be shown from here on.
    try {
      await contactsCache.refresh(store).timeout(const Duration(seconds: 5));
    } catch (e) {
      Logs().w('[Push] refreshing contacts failed: $e');
    }
  }

  // The room may not have synced yet, so a Trustwork card brings its own title.
  final card = trustworkNotification(event, contactsCache, l10n);

  // Calculate the body
  final body = card != null
      ? card.body
      : event.type == EventTypes.Encrypted
      ? l10n.newMessageInFluffyChat
      : await event.calcLocalizedBody(
          matrixLocals,
          plaintextBody: true,
          withSenderNamePrefix: false,
          hideReply: true,
          hideEdit: true,
          removeMarkdown: true,
        );

  // The person object for the android message style notification
  final avatar = event.room.avatar;
  final senderAvatar = event.room.isDirectChat
      ? avatar
      : event.senderFromMemoryOrFallback.avatarUrl;

  Uint8List? roomAvatarFile, senderAvatarFile;
  try {
    roomAvatarFile = avatar == null
        ? null
        : await client
              .downloadMxcCached(
                avatar,
                thumbnailMethod: ThumbnailMethod.crop,
                width: notificationAvatarDimension,
                height: notificationAvatarDimension,
                animated: false,
                isThumbnail: true,
                rounded: true,
              )
              .timeout(const Duration(seconds: 3));
  } catch (e, s) {
    Logs().e('Unable to get avatar picture', e, s);
  }
  try {
    senderAvatarFile = event.room.isDirectChat
        ? roomAvatarFile
        : senderAvatar == null
        ? null
        : await client
              .downloadMxcCached(
                senderAvatar,
                thumbnailMethod: ThumbnailMethod.crop,
                width: notificationAvatarDimension,
                height: notificationAvatarDimension,
                animated: false,
                isThumbnail: true,
                rounded: true,
              )
              .timeout(const Duration(seconds: 3));
  } catch (e, s) {
    Logs().e('Unable to get avatar picture', e, s);
  }

  final id = notification.roomId.hashCode;

  final senderName = card?.title ?? visibleName(event.senderId, contactsCache);
  // Show notification

  final newMessage = Message(
    body,
    event.originServerTs,
    Person(
      bot: event.messageType == MessageTypes.Notice,
      key: event.senderId,
      name: senderName,
      icon: senderAvatarFile == null
          ? null
          : ByteArrayAndroidIcon(senderAvatarFile),
    ),
  );

  final messagingStyleInformation = PlatformInfos.isAndroid
      ? await AndroidFlutterLocalNotificationsPlugin()
            .getActiveNotificationMessagingStyle(id: id)
      : null;
  messagingStyleInformation?.messages?.add(newMessage);

  final roomName =
      card?.title ?? contactRequestRoomTitle(event.room, contactsCache, l10n);

  // No quick reply into an unaccepted incoming contact request (gate P1):
  // neither on the request itself nor on anything else while it is pending.
  final canReply =
      event.type != contactRequestEventType &&
      pendingIncomingContactRequest(event.room, contactsCache) == null;

  final notificationGroupId = event.room.isDirectChat
      ? 'directChats'
      : 'groupChats';
  final groupName = event.room.isDirectChat ? l10n.directChats : l10n.groups;

  final messageRooms = AndroidNotificationChannelGroup(
    notificationGroupId,
    groupName,
  );
  final roomsChannel = AndroidNotificationChannel(
    event.room.id,
    roomName,
    groupId: notificationGroupId,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannelGroup(messageRooms);
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(roomsChannel);

  final androidPlatformChannelSpecifics = AndroidNotificationDetails(
    AppConfig.pushNotificationsChannelId,
    l10n.incomingMessages,
    number: notification.counts?.unread,
    category: AndroidNotificationCategory.message,
    shortcutId: event.room.id,
    styleInformation:
        messagingStyleInformation ??
        MessagingStyleInformation(
          Person(
            name: senderName,
            icon: roomAvatarFile == null
                ? null
                : ByteArrayAndroidIcon(roomAvatarFile),
            key: event.roomId,
            important: event.room.isFavourite,
          ),
          conversationTitle: event.room.isDirectChat ? null : roomName,
          groupConversation: !event.room.isDirectChat,
          messages: [newMessage],
        ),
    ticker: card != null
        ? '${card.title}: ${card.body}'
        : event.calcLocalizedBodyFallback(
            matrixLocals,
            plaintextBody: true,
            withSenderNamePrefix: !event.room.isDirectChat,
            hideReply: true,
            hideEdit: true,
            removeMarkdown: true,
          ),
    importance: Importance.high,
    priority: Priority.max,
    groupKey: event.room.spaceParents.firstOrNull?.roomId ?? 'rooms',
    actions: event.type == EventTypes.RoomMember || !useNotificationActions
        ? null
        : <AndroidNotificationAction>[
            if (canReply)
              AndroidNotificationAction(
                FluffyChatNotificationActions.reply.name,
                l10n.reply,
                inputs: [
                  AndroidNotificationActionInput(label: l10n.writeAMessage),
                ],
                cancelNotification: false,
                allowGeneratedReplies: true,
                semanticAction: SemanticAction.reply,
              ),
            AndroidNotificationAction(
              FluffyChatNotificationActions.markAsRead.name,
              l10n.markAsRead,
              semanticAction: SemanticAction.markAsRead,
            ),
          ],
  );
  const iOSPlatformChannelSpecifics = DarwinNotificationDetails();
  final platformChannelSpecifics = NotificationDetails(
    android: androidPlatformChannelSpecifics,
    iOS: iOSPlatformChannelSpecifics,
  );

  final title = roomName;

  if (PlatformInfos.isAndroid && messagingStyleInformation == null) {
    await _setShortcut(event, l10n, title, roomAvatarFile);
  }

  await flutterLocalNotificationsPlugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: platformChannelSpecifics,
    payload: FluffyChatPushPayload(
      client.clientName,
      event.room.id,
      event.eventId,
    ).toString(),
  );
  Logs().v('Push helper has been completed!');
}

class FluffyChatPushPayload {
  final String? clientName, roomId, eventId;

  FluffyChatPushPayload(this.clientName, this.roomId, this.eventId);

  factory FluffyChatPushPayload.fromString(String payload) {
    final parts = payload.split('|');
    if (parts.length != 3) {
      return FluffyChatPushPayload(null, null, null);
    }
    return FluffyChatPushPayload(parts.first, parts[1], parts[2]);
  }

  @override
  String toString() => '$clientName|$roomId|$eventId';
}

/// Creates a shortcut for Android platform but does not block displaying the
/// notification. This is optional but provides a nicer view of the
/// notification popup.
Future<void> _setShortcut(
  Event event,
  L10n l10n,
  String title,
  Uint8List? avatarFile,
) async {
  final flutterShortcuts = FlutterShortcuts();
  await flutterShortcuts.initialize(debug: !kReleaseMode);
  await flutterShortcuts.pushShortcutItem(
    shortcut: ShortcutItem(
      id: event.room.id,
      action: AppConfig.inviteLinkPrefix + event.room.id,
      shortLabel: title,
      conversationShortcut: true,
      icon: avatarFile == null ? null : base64Encode(avatarFile),
      shortcutIconAsset: avatarFile == null
          ? ShortcutIconAsset.androidAsset
          : ShortcutIconAsset.memoryAsset,
      isImportant: event.room.isFavourite,
    ),
  );
}
