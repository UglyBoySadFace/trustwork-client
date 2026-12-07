import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/serializer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';

/// Cache of the user's business accounts (and open invitations), refreshed
/// alongside the contacts cache. [accounts] notifies, so the "you are using
/// a business account" indicator and the business screens stay in step with
/// switches made anywhere in the app.
///
/// Which account the user acts for lives on the server. The last list the
/// server returned is therefore kept in [SharedPreferences] too: after a
/// restart with a failed first fetch the app still shows that the user is
/// switched into a business, instead of silently looking personal.
class BusinessAccountsService {
  static final instance = BusinessAccountsService._();
  BusinessAccountsService._();

  @visibleForTesting
  BusinessAccountsService.forTesting();

  static const statusApproved = 'approved';

  /// Older applications that wait for staff review.
  static const statusPending = 'pending';

  /// Created, waiting for the code sent to the company's Data Box.
  static const statusPendingVerification = 'pending_verification';
  static const statusRejected = 'rejected';
  static const memberJoined = 'joined';
  static const memberInvited = 'invited';
  static const roleAdmin = 'admin';

  static const storageKey = 'tw_business_accounts_cache';

  /// Waits between the attempts of [refreshWithRetry].
  static const retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 20),
    Duration(seconds: 60),
  ];

  static const _listType = FullType(BuiltList, [FullType(BusinessAccount)]);

  final ValueNotifier<List<BusinessAccount>> accounts = ValueNotifier(const []);

  SharedPreferences? _store;

  /// Every [refresh] takes the next number; [_applied] is the newest one
  /// whose result (or [clear]) is what [accounts] holds. A response that
  /// arrives after a newer one was applied is dropped, so a slow request
  /// can't put a stale "active" flag — or a logged-out user's accounts —
  /// back.
  int _generation = 0;
  int _applied = 0;

  /// Accounts I am a member of, in any review state.
  List<BusinessAccount> get linked =>
      accounts.value.where((a) => a.myStatus == memberJoined).toList();

  /// Invitations waiting for my answer.
  List<BusinessAccount> get invitations =>
      accounts.value.where((a) => a.myStatus == memberInvited).toList();

  /// Accounts I can switch into: joined and approved.
  List<BusinessAccount> get usable =>
      linked.where((a) => a.status == statusApproved).toList();

  /// The account I am currently acting for, or null when personal.
  BusinessAccount? get active {
    for (final account in accounts.value) {
      if (account.isActive == true) return account;
    }
    return null;
  }

  BusinessAccount? findById(int id) {
    for (final account in accounts.value) {
      if (account.id == id) return account;
    }
    return null;
  }

  static bool isAdmin(BusinessAccount account) => account.myRole == roleAdmin;

  /// Shows the list the server returned last time until [refresh] lands,
  /// and remembers [store] for later writes.
  void loadFromStore(SharedPreferences store) {
    _store = store;
    final raw = store.getString(storageKey);
    if (raw == null) return;
    try {
      final cached =
          standardSerializers.deserialize(
                jsonDecode(raw),
                specifiedType: _listType,
              )
              as BuiltList<BusinessAccount>;
      accounts.value = cached.toList();
    } catch (_) {
      // An unreadable cache (e.g. after a model change) is just dropped.
      unawaited(store.remove(storageKey));
    }
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    final fetched = await TrustworkApiService.instance.listBusinessAccounts();
    if (generation < _applied) return;
    _applied = generation;
    accounts.value = fetched.toList();
    _persist(fetched);
  }

  /// [refresh], tried again after [delays] when it fails. For the refresh
  /// at app start and resume, where nobody is looking at an error. Gives up
  /// quietly; stops early once anything newer was applied.
  Future<void> refreshWithRetry({List<Duration> delays = retryDelays}) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await refresh();
        return;
      } catch (_) {
        if (attempt >= delays.length) return;
      }
      final before = _applied;
      await Future<void>.delayed(delays[attempt]);
      if (_applied != before) return;
    }
  }

  /// Switches into [accountId] and refreshes the cache.
  Future<void> activate(int accountId) async {
    await TrustworkApiService.instance.activateBusinessAccount(accountId);
    await refresh();
  }

  /// Switches back to the personal account and refreshes the cache.
  Future<void> deactivate() async {
    await TrustworkApiService.instance.deactivateBusinessAccount();
    await refresh();
  }

  /// Forgets everything (logout), including what is still on its way.
  void clear() {
    _applied = ++_generation;
    accounts.value = const [];
    unawaited(_store?.remove(storageKey));
  }

  void _persist(BuiltList<BusinessAccount> fetched) {
    final store = _store;
    if (store == null) return;
    try {
      final encoded = jsonEncode(
        standardSerializers.serialize(fetched, specifiedType: _listType),
      );
      unawaited(store.setString(storageKey, encoded));
    } catch (_) {
      // Persisting is a convenience; the in-memory list is already current.
    }
  }
}
