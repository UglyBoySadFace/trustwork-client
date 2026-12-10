import 'dart:async';

import 'package:flutter/material.dart';

import 'package:dio/dio.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/contact_requests/contact_request_data_sheet.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/extra_id_stamps.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'bubble_meta.dart';
import 'chat_bubble.dart';
import 'day_divider.dart';

const _eventTypeAccepted = 'com.trustwork.contact_accepted';

/// What the target did with an incoming contact request.
enum ContactRequestOutcome { accepted, declined, blocked }

/// The target's actions on one incoming contact request [event]: Accept,
/// Decline, Block and Request more info.
///
/// The pending-request bar in the composer slot (`PendingRequestActionBar`,
/// plan 21) triggers them, and the request's timeline card
/// ([ContactRequestBubble]) shows the outcome. Both get the same instance
/// from [of], so the in-flight and resolved states don't depend on either
/// widget staying mounted.
class ContactRequestActions extends ChangeNotifier {
  ContactRequestActions._(this.event);

  static final Map<String, ContactRequestActions> _byEventId = {};

  /// The shared actions of the contact request [event].
  static ContactRequestActions of(Event event) => _byEventId.putIfAbsent(
    event.eventId,
    () => ContactRequestActions._(event),
  );

  @visibleForTesting
  static void reset() => _byEventId.clear();

  final Event event;

  ContactRequestOutcome? _resolved;
  ContactRequestOutcome? _inFlight;
  bool _loadingSheet = false;

  /// Set once the middleware confirmed an action in this session.
  ContactRequestOutcome? get resolved => _resolved;

  /// The action whose request is in flight.
  ContactRequestOutcome? get inFlight => _inFlight;

  /// True while "Request more info" loads the request or its sheet is open.
  bool get loadingSheet => _loadingSheet;

  /// No action can start while another one runs.
  bool get busy => _inFlight != null || _loadingSheet;

  int? get requestId => event.content.tryGet<int>('request_id');

  String get requesterMatrixId =>
      event.content.tryGet<String>('requester_matrix_id') ?? event.senderId;

  String get requesterDisplayName =>
      event.content.tryGet<String>('requester_display_name') ??
      event.content.tryGet<String>('requester_matrix_id') ??
      'Unknown';

  Future<void> accept(BuildContext context) => _act(
    context,
    ContactRequestOutcome.accepted,
    TrustworkApiService.instance.acceptContactRequest,
  );

  Future<void> decline(BuildContext context) => _act(
    context,
    ContactRequestOutcome.declined,
    TrustworkApiService.instance.declineContactRequest,
  );

  Future<void> block(BuildContext context) => _act(
    context,
    ContactRequestOutcome.blocked,
    TrustworkApiService.instance.blockContactRequest,
  );

  Future<void> _act(
    BuildContext context,
    ContactRequestOutcome outcome,
    Future<Object?> Function(int id) call,
  ) async {
    final id = requestId;
    if (id == null || busy || _resolved != null) return;
    // The bar leaves the tree once the request resolves, so everything the
    // follow-up needs is read before the request.
    final matrix = Matrix.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _inFlight = outcome;
    notifyListeners();
    try {
      await call(id);
      _resolved = outcome;
      unawaited(matrix.refreshIncomingRequestCount());
      if (outcome == ContactRequestOutcome.accepted) {
        // The contacts cache's revision unlocks the composer (gate P1) and
        // flips the header to "(Verified)".
        unawaited(matrix.contactsCache.refresh(matrix.store));
        // Mark as a DM so the call button and other DM affordances appear.
        unawaited(event.room.addToDirectChat(event.senderId));
        // Notify the requester's side via a room event (fire-and-forget;
        // may fail silently if the room has restricted power levels).
        unawaited(
          event.room
              .sendEvent({}, type: _eventTypeAccepted)
              .catchError((_) => ''),
        );
      }
    } on DioException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(TrustworkApiService.friendlyError(e))),
      );
    } finally {
      _inFlight = null;
      notifyListeners();
    }
  }

  Future<void> requestMoreInfo(BuildContext context) async {
    final id = requestId;
    if (id == null || busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final notFound = L10n.of(context).contactRequestNotFound;
    _loadingSheet = true;
    notifyListeners();
    try {
      final ticket = ExtraIdStamps.instance.ticket();
      final requests = await TrustworkApiService.instance
          .getIncomingContactRequests();
      ExtraIdStamps.instance.absorb(requests, ticket: ticket);
      final request = requests.where((r) => r.id == id).firstOrNull;
      if (!context.mounted) return;
      if (request == null) {
        messenger.showSnackBar(SnackBar(content: Text(notFound)));
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ContactRequestDataSheet(
          requesterDisplayName: requesterDisplayName,
          requesterMatrixId: event.senderId,
          sharingPreferences: request.requesterSharingPreferences,
          room: event.room,
        ),
      );
    } on DioException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(TrustworkApiService.friendlyError(e))),
      );
    } finally {
      _loadingSheet = false;
      notifyListeners();
    }
  }
}

/// A `com.trustwork.contact_request` event in the timeline.
///
/// - The target (CHAT_unknown, decision C4 (a)): a compact system row
///   ("X wants to connect", plus the outcome once there is one) above the
///   request's initial message as an incoming bubble. The actions live in
///   the composer slot (`PendingRequestActionBar`); the bubble has none.
/// - The requester: the "Connection request sent" card, waiting until the
///   target accepts.
class ContactRequestBubble extends StatefulWidget {
  final Event event;

  const ContactRequestBubble({required this.event, super.key});

  /// Gap between the system row and the initial message's bubble.
  static const double systemRowGap = ChatBubble.spacing;

  @override
  State<ContactRequestBubble> createState() => _ContactRequestBubbleState();
}

class _ContactRequestBubbleState extends State<ContactRequestBubble> {
  bool _accepted = false;
  StreamSubscription<Event>? _acceptanceSub;

  bool get _isSender =>
      widget.event.senderId == widget.event.room.client.userID;

  String get _targetMatrixId =>
      widget.event.content.tryGet<String>('target_matrix_id') ?? '';

  String? get _initialMessage =>
      widget.event.content.tryGet<String>('initial_message');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isSender) return;
    if (!_accepted) {
      _accepted = Matrix.of(context).contactsCache.isContact(_targetMatrixId);
    }
    if (_acceptanceSub != null) return;
    _acceptanceSub = widget.event.room.client.onTimelineEvent.stream
        .where(
          (e) =>
              e.roomId == widget.event.room.id && e.type == _eventTypeAccepted,
        )
        .listen((_) {
          if (!mounted) return;
          setState(() => _accepted = true);
        });
  }

  @override
  void dispose() {
    _acceptanceSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isSender) return _buildRequesterCard(context);
    final actions = ContactRequestActions.of(widget.event);
    return ListenableBuilder(
      listenable: actions,
      builder: (context, _) => _buildTargetView(context, actions),
    );
  }

  /// The system row and the initial message as an incoming bubble.
  Widget _buildTargetView(BuildContext context, ContactRequestActions actions) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final contacts = Matrix.of(context).contactsCache;

    // History: an outcome from this session, or an accept that already
    // made the requester a contact.
    final outcome =
        actions.resolved ??
        (contacts.isContact(actions.requesterMatrixId)
            ? ContactRequestOutcome.accepted
            : null);
    final status = switch (outcome) {
      ContactRequestOutcome.accepted => l10n.contactRequestYouAccepted,
      ContactRequestOutcome.declined => l10n.contactRequestYouDeclined,
      ContactRequestOutcome.blocked => l10n.contactRequestYouBlocked,
      null => actions.requestId == null ? l10n.contactRequestInvalid : null,
    };

    final message = _initialMessage;
    // Orange while the requester is unknown, blue once they are a contact.
    final tone = bubbleToneFor(
      widget.event.senderId,
      ownUserId: widget.event.room.client.userID,
      contacts: contacts,
    );

    // Sent on behalf of a company. Once accepted, the contacts cache (the
    // server's word) decides; until then the card is all there is.
    final business = contacts.isContact(actions.requesterMatrixId)
        ? contacts.business(actions.requesterMatrixId)
        : contactRequestBusiness(widget.event);

    final systemStyle = DayDivider.labelStyle(tokens, brightness);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ContactRequestBubble.systemRowGap,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (business != null)
              Padding(
                key: const Key('ContactRequestBusiness'),
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BusinessLogo(
                      logoUrl: business.logoUrl,
                      client: widget.event.room.client,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      business.name,
                      textAlign: TextAlign.center,
                      style: tokens.nameList.copyWith(
                        color: tokens.onSurfaceStrong,
                      ),
                    ),
                    if (business.description?.isNotEmpty ?? false)
                      Text(
                        business.description!,
                        textAlign: TextAlign.center,
                        style: systemStyle,
                      ),
                  ],
                ),
              ),
            Text(
              business == null
                  ? l10n.contactRequestWantsToConnect(
                      actions.requesterDisplayName,
                    )
                  : l10n.businessWantsToConnect(
                      actions.requesterDisplayName,
                      business.name,
                    ),
              textAlign: TextAlign.center,
              style: systemStyle,
            ),
            if (status != null)
              Text(status, textAlign: TextAlign.center, style: systemStyle),
          ],
        ),
        if (message != null && message.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChatBubble(
              tone: tone,
              meta: BubbleMeta(
                time: widget.event.originServerTs.localizedTimeOfDay(context),
                tone: tone,
              ),
              child: Text(
                message,
                style: ChatBubble.textStyle(
                  tokens,
                  color: ChatBubble.foregroundFor(tone, tokens, brightness),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// The requester's own card, inside their own bubble.
  Widget _buildRequesterCard(BuildContext context) {
    final l10n = L10n.of(context);
    final tokens = TrustworkTokens.of(context);
    final foreground = ChatBubble.foregroundFor(
      BubbleTone.own,
      tokens,
      Theme.of(context).brightness,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        color: tokens.infoWindow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ChatBubble.radius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.person_add_outlined, color: foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.connectionRequestSent,
                      style: tokens.nameList.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _accepted
                    ? l10n.connectionRequestAccepted
                    : l10n.waitingForContactToRespond(_targetMatrixId),
                style: ChatBubble.textStyle(
                  tokens,
                  color: _accepted ? tokens.accept : foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
