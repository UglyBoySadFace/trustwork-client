import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/contacts/contacts_cache.dart';
import 'package:fluffychat/utils/trustwork_api_service.dart';
import 'package:fluffychat/utils/trustwork_identity.dart';

typedef IncomingContactRequestsLoader =
    Future<Iterable<IncomingContactRequest>> Function();

/// Who the call screen says is on the other end.
@immutable
class CallerIdentity {
  /// The peer's MXID, or null when the call room has no single peer.
  final String? peerMxid;

  /// Name to render: the contact label, the requester's display name
  /// (incoming stranger with a pending request) or the formatted ID.
  final String name;

  /// `420 776 836 170`, empty when the MXID has no digits or is unknown.
  final String trustworkId;
  final bool isContact;
  final bool isOutgoing;

  /// True while the incoming-request lookup is in flight.
  final bool loading;

  /// The company the peer is calling for, when they reached the user on
  /// behalf of a business account. The call screen then leads with the
  /// company and shows [name] as "Calling by". Never set for outgoing calls.
  final ContactBusiness? business;

  /// The Extra ID of mine the peer dialled (Figma 1738:4694 "CALLING
  /// BECAUSE: <label>" + its picture). Only I ever see it. Never set for
  /// outgoing calls.
  final ExtraIdStamp? extraId;

  const CallerIdentity({
    required this.peerMxid,
    required this.name,
    required this.trustworkId,
    required this.isContact,
    required this.isOutgoing,
    this.loading = false,
    this.business,
    this.extraId,
  });

  /// A known peer that isn't an accepted contact.
  bool get isStranger => peerMxid != null && !isContact;

  /// "CALLER IS NOT YOUR CONTACT": incoming calls from strangers only.
  bool get showNotContactBadge => isStranger && !isOutgoing;

  /// The ID line is redundant when the name already is the ID.
  bool get showTrustworkId => trustworkId.isNotEmpty && name != trustworkId;

  CallerIdentity copyWith({
    String? name,
    bool? isContact,
    bool? loading,
    ContactBusiness? business,
    ExtraIdStamp? extraId,
  }) => CallerIdentity(
    peerMxid: peerMxid,
    name: name ?? this.name,
    trustworkId: trustworkId,
    isContact: isContact ?? this.isContact,
    isOutgoing: isOutgoing,
    loading: loading ?? this.loading,
    business: business ?? this.business,
    extraId: extraId ?? this.extraId,
  );

  @override
  bool operator ==(Object other) =>
      other is CallerIdentity &&
      other.peerMxid == peerMxid &&
      other.name == name &&
      other.trustworkId == trustworkId &&
      other.isContact == isContact &&
      other.isOutgoing == isOutgoing &&
      other.loading == loading &&
      other.business == business &&
      other.extraId == extraId;

  @override
  int get hashCode => Object.hash(
    peerMxid,
    name,
    trustworkId,
    isContact,
    isOutgoing,
    loading,
    business,
    extraId,
  );
}

/// Resolves the caller name for one call.
///
/// - contact → `ContactsCache.label`
/// - incoming stranger → `requester.display_name` of their incoming contact
///   request (the requester consented by calling), else the formatted ID
/// - outgoing to a stranger → always the formatted ID (target stays hidden)
///
/// The lookup runs at most once per view model, and the dialer keeps one
/// view model per call, so the result is cached for the call's lifetime.
class CallerIdentityViewModel extends ValueNotifier<CallerIdentity> {
  final ContactsCache contactsCache;
  final IncomingContactRequestsLoader _loadIncomingRequests;
  bool _disposed = false;
  bool _lookupStarted = false;
  String? _requesterName;
  ContactBusiness? _requesterBusiness;
  ExtraIdStamp? _extraId;

  CallerIdentityViewModel({
    required String? peerMxid,
    required bool isOutgoing,
    required this.contactsCache,
    required String fallbackName,
    IncomingContactRequestsLoader? loadIncomingRequests,
  }) : _loadIncomingRequests =
           loadIncomingRequests ??
           TrustworkApiService.instance.getIncomingContactRequests,
       super(
         initialFor(
           peerMxid: peerMxid,
           isOutgoing: isOutgoing,
           contactsCache: contactsCache,
           fallbackName: fallbackName,
         ),
       ) {
    lookUpRequesterName();
  }

  /// Formatted ID, or the raw MXID when it has no digits.
  static String opaqueNameFor(String mxid) {
    final id = formatTrustworkId(mxid);
    return id.isEmpty ? mxid : id;
  }

  static CallerIdentity initialFor({
    required String? peerMxid,
    required bool isOutgoing,
    required ContactsCache contactsCache,
    required String fallbackName,
  }) {
    if (peerMxid == null) {
      return CallerIdentity(
        peerMxid: null,
        name: fallbackName,
        trustworkId: '',
        isContact: false,
        isOutgoing: isOutgoing,
      );
    }
    final isContact = contactsCache.isContact(peerMxid);
    return CallerIdentity(
      peerMxid: peerMxid,
      name: isContact ? contactsCache.label(peerMxid) : opaqueNameFor(peerMxid),
      trustworkId: formatTrustworkId(peerMxid),
      isContact: isContact,
      isOutgoing: isOutgoing,
      loading: !isContact && !isOutgoing,
      // A business contact calling back in: still the company.
      business: isContact && !isOutgoing
          ? contactsCache.business(peerMxid)
          : null,
    );
  }

  /// Fetches the incoming requests once for an incoming stranger call.
  Future<void> lookUpRequesterName() async {
    final peer = value.peerMxid;
    if (_lookupStarted || peer == null || value.isOutgoing || value.isContact) {
      return;
    }
    _lookupStarted = true;
    try {
      final requests = await _loadIncomingRequests();
      final matches = requests
          .where((r) => r.requester.matrixUserId == peer)
          .toList();
      final match =
          matches.where((r) => r.status == 'pending').firstOrNull ??
          matches.firstOrNull;
      final name = match?.requester.displayName.trim();
      if (name != null && name.isNotEmpty) _requesterName = name;
      // The request was sent on behalf of a business account.
      if (match?.business case final business?) {
        _requesterBusiness = ContactBusiness(
          id: business.id,
          name: business.name,
          description: business.description,
          logoUrl: business.logoUrl,
        );
      }
      // They dialled one of my Extra IDs.
      _extraId = match?.extraId;
    } catch (e, s) {
      Logs().w('[VOIP] caller name lookup failed for $peer', e, s);
    }
    if (_disposed) return;
    final current = value;
    value = current.isContact
        ? current.copyWith(loading: false, extraId: _extraId)
        : current.copyWith(
            name: _requesterName ?? opaqueNameFor(peer),
            loading: false,
            business: _requesterBusiness,
            extraId: _extraId,
          );
  }

  /// Re-reads the contacts cache, e.g. after answering accepted the request.
  void refreshContactStatus() {
    final peer = value.peerMxid;
    if (_disposed || peer == null) return;
    final isContact = contactsCache.isContact(peer);
    if (isContact == value.isContact) return;
    value = value.copyWith(
      isContact: isContact,
      name: isContact
          ? contactsCache.label(peer)
          : value.isOutgoing
          ? opaqueNameFor(peer)
          : _requesterName ?? opaqueNameFor(peer),
      business: isContact && !value.isOutgoing
          ? contactsCache.business(peer)
          : null,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
