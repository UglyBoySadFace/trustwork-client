import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/new_private_chat/new_private_chat_view.dart';
import 'package:fluffychat/utils/call_to_connect.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/restricted_user_search.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';
import 'package:fluffychat/widgets/matrix.dart';
import '../../widgets/adaptive_dialogs/user_dialog.dart';

class NewPrivateChat extends StatefulWidget {
  const NewPrivateChat({super.key});

  @override
  NewPrivateChatController createState() => NewPrivateChatController();
}

class NewPrivateChatController extends State<NewPrivateChat> {
  final TextEditingController controller = TextEditingController();
  final TextEditingController initialMessageController =
      TextEditingController();
  final FocusNode textFieldFocus = FocusNode();

  Future<List<Profile>>? searchResponse;
  bool isSendingRequest = false;
  // 'pending' | 'accepted' | null
  String? sendRequestStatus;
  String? sendRequestError;

  Timer? _searchCoolDown;

  static const Duration _coolDown = Duration(milliseconds: 500);

  @override
  void dispose() {
    controller.dispose();
    initialMessageController.dispose();
    textFieldFocus.dispose();
    _searchCoolDown?.cancel();
    super.dispose();
  }

  bool get looksLikeMxid {
    final text = controller.text.trim();
    return text.startsWith('@') && text.contains(':') && text.length > 4;
  }

  /// MXID of an unknown Trustwork number picked on the dialpad.
  String? pickedMxid;

  /// The Extra ID suffix when the picked number was one of their Extra IDs.
  int? pickedExtraId;

  /// Who the contact request goes to: the dialpad pick, else a typed MXID.
  String? get targetMxid =>
      pickedMxid ?? (looksLikeMxid ? controller.text.trim() : null);

  /// "Start a chat with an unknown Trustwork ID": the number comes back from
  /// the dialpad page unless it belongs to a contact (that page opens it).
  void startChatWithNumber() async {
    final target = await context.push<TrustworkDialTarget>(
      '/rooms/newprivatechat/number',
    );
    if (target == null || !mounted) return;
    setState(() {
      pickedMxid = target.mxid;
      pickedExtraId = target.extraId;
      sendRequestStatus = null;
      sendRequestError = null;
    });
  }

  /// A contact's 1:1 chat, or the user dialog when none is synced yet.
  void openContact(Profile profile) {
    final client = Matrix.of(context).client;
    final roomId = client.getDirectChatFromUserId(profile.userId);
    if (roomId != null && client.getRoomById(roomId) != null) {
      context.go('/rooms/$roomId');
      return;
    }
    openUserModal(profile);
  }

  void searchUsers([String? input]) async {
    final searchTerm = input ?? controller.text;
    if (searchTerm.isEmpty) {
      _searchCoolDown?.cancel();
      setState(() {
        searchResponse = _searchCoolDown = null;
        pickedMxid = pickedExtraId = null;
        sendRequestStatus = null;
        sendRequestError = null;
      });
      return;
    }

    setState(() {
      pickedMxid = pickedExtraId = null;
      sendRequestStatus = null;
      sendRequestError = null;
    });
    _searchCoolDown?.cancel();
    _searchCoolDown = Timer(_coolDown, () {
      setState(() {
        searchResponse = _searchUser(searchTerm);
      });
    });
  }

  Future<void> sendContactRequest() async {
    final mxid = targetMxid;
    if (mxid == null) {
      setState(() => sendRequestError = L10n.of(context).invalidMxid);
      return;
    }
    final msg = initialMessageController.text.trim();
    setState(() {
      isSendingRequest = true;
      sendRequestError = null;
      sendRequestStatus = null;
    });
    try {
      final matrixClient = Matrix.of(context).client;
      final knownRoomIds = matrixClient.rooms.map((r) => r.id).toSet();
      await TrustworkApiService.instance.createContactRequest(
        mxid,
        initialMessage: msg.isEmpty ? null : msg,
        extraId: pickedMxid == null ? null : pickedExtraId,
      );
      if (!mounted) return;
      setState(() => isSendingRequest = false);
      await _navigateToRequestRoom(matrixClient, mxid, knownRoomIds);
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 409) {
        await _handleAlreadyConnected(mxid);
        return;
      }
      setState(() {
        sendRequestError = TrustworkApiService.friendlyError(e);
        isSendingRequest = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        sendRequestError = e.toString();
        isSendingRequest = false;
      });
    }
  }

  // Already contacts or a request is already pending — the local cache may
  // be stale (e.g. contacts created by a group join). Refresh it and tell
  // the user instead of failing silently. Mirrors
  // UserDialog's _SendRequestAction / _CallToConnectAction handling.
  Future<void> _handleAlreadyConnected(String mxid) async {
    final matrix = Matrix.of(context);
    await matrix.refreshContactsAndGroups().catchError((_) {});
    if (!mounted) return;
    if (matrix.contactsCache.isContact(mxid)) {
      setState(() => isSendingRequest = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).alreadyConnected)),
      );
    } else {
      context.go('/rooms/contacts/requests');
    }
  }

  // Waits up to 10s for the backend-created room to appear in the Matrix
  // client, then navigates there. Snapshots known rooms before the API call
  // so only genuinely new rooms are considered.
  Future<void> _navigateToRequestRoom(
    Client matrixClient,
    String targetMxid,
    Set<String> knownRoomIds,
  ) async {
    var roomId = _findNewRoom(matrixClient, targetMxid, knownRoomIds);
    if (roomId == null) {
      await for (final _ in matrixClient.onSync.stream.timeout(
        const Duration(seconds: 10),
        onTimeout: (sink) => sink.close(),
      )) {
        roomId = _findNewRoom(matrixClient, targetMxid, knownRoomIds);
        if (roomId != null) break;
      }
    }
    if (!mounted) return;
    if (roomId != null) {
      context.go('/rooms/$roomId');
    } else {
      context.go('/rooms');
    }
  }

  Future<void> callToConnect() async {
    final mxid = targetMxid;
    if (mxid == null) {
      setState(() => sendRequestError = L10n.of(context).invalidMxid);
      return;
    }
    final msg = initialMessageController.text.trim();
    setState(() {
      isSendingRequest = true;
      sendRequestError = null;
      sendRequestStatus = null;
    });
    try {
      final outcome = await startCallToConnect(
        matrix: Matrix.of(context),
        mxid: mxid,
        initialMessage: msg,
        extraId: pickedMxid == null ? null : pickedExtraId,
      );
      if (!mounted) return;
      switch (outcome) {
        case CallToConnectStarted(:final roomId):
          setState(() => isSendingRequest = false);
          context.go('/rooms/$roomId');
        case CallToConnectRoomUnavailable():
          setState(() {
            sendRequestError = L10n.of(context).callToConnectRoomUnavailable;
            isSendingRequest = false;
          });
        case CallToConnectBusy():
          setState(() {
            sendRequestError = L10n.of(context).alreadyInACall;
            isSendingRequest = false;
          });
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 409) {
        await _handleAlreadyConnected(mxid);
        return;
      }
      setState(() {
        sendRequestError = TrustworkApiService.friendlyError(e);
        isSendingRequest = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        sendRequestError = e.toLocalizedString(context);
        isSendingRequest = false;
      });
    }
  }

  // Finds a room that (a) wasn't there before the API call and (b) has the
  // target as a member. Doesn't rely on lastEvent or m.direct.
  static String? _findNewRoom(
    Client client,
    String targetMxid,
    Set<String> knownRoomIds,
  ) {
    for (final room in client.rooms) {
      if (knownRoomIds.contains(room.id)) continue;
      if (room.getParticipants().any((m) => m.id == targetMxid)) {
        return room.id;
      }
    }
    return null;
  }

  Future<List<Profile>> _searchUser(String searchTerm) => Future.value(
    restrictedUserSearch(Matrix.of(context).contactsCache, searchTerm),
  );

  void copyUserId() async {
    await Clipboard.setData(
      ClipboardData(text: Matrix.of(context).client.userID!),
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(L10n.of(context).copiedToClipboard)));
  }

  void openUserModal(Profile profile) =>
      UserDialog.show(context: context, profile: profile);

  @override
  Widget build(BuildContext context) => NewPrivateChatView(this);
}
