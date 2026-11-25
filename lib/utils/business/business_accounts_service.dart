import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';

import 'package:fluffychat/utils/trustwork_api_service.dart';

/// In-memory cache of the user's business accounts (and open invitations),
/// refreshed alongside the contacts cache. [accounts] notifies, so the
/// "you are using a business account" indicator and the business screens
/// stay in step with switches made anywhere in the app.
class BusinessAccountsService {
  static final instance = BusinessAccountsService._();
  BusinessAccountsService._();

  @visibleForTesting
  BusinessAccountsService.forTesting();

  static const statusApproved = 'approved';
  static const statusPending = 'pending';
  static const statusRejected = 'rejected';
  static const memberJoined = 'joined';
  static const memberInvited = 'invited';
  static const roleAdmin = 'admin';

  final ValueNotifier<List<BusinessAccount>> accounts = ValueNotifier(const []);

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

  Future<void> refresh() async {
    final fetched = await TrustworkApiService.instance.listBusinessAccounts();
    accounts.value = fetched.toList();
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

  /// Forgets everything (logout).
  void clear() => accounts.value = const [];
}
