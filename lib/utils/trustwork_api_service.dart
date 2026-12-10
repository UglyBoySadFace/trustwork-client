import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:api_client/api_client.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:fluffychat/config/app_config.dart';

class TrustworkApiService {
  static const _keyAccessToken = 'tw_access_token';
  static const _keyRefreshToken = 'tw_refresh_token';
  static const _keyMatrixPassword = 'tw_matrix_password';

  static final instance = TrustworkApiService._();
  TrustworkApiService._();

  final _authExpiredController = StreamController<void>.broadcast();

  /// Fires when the Trustwork session is definitively expired — the refresh
  /// token itself returned 401, meaning re-authentication is required.
  /// Tokens are cleared before the event is emitted.
  Stream<void> get onAuthExpired => _authExpiredController.stream;

  /// 401 detail the middleware sends once this phone's session was ended by a
  /// login on another phone (Trustwork allows one device per user).
  static const sessionReplacedDetail = 'session_replaced';

  final _sessionReplacedController = StreamController<void>.broadcast();

  /// Fires when the user signed in on another phone. Always followed by (or
  /// alongside) [onAuthExpired]; listeners use it to explain *why*.
  Stream<void> get onSessionReplaced => _sessionReplacedController.stream;

  final _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.trustworkApiBaseUrl,
      connectTimeout: const Duration(milliseconds: 5000),
      receiveTimeout: const Duration(milliseconds: 10000),
    ),
  )..interceptors.add(_RedactingLogInterceptor());

  /// Test-only access to the underlying [Dio] instance (e.g. for swapping
  /// `httpClientAdapter` with a mock).
  @visibleForTesting
  Dio get dio => _dio;

  late final _apiClient = ApiClient(dio: _dio);
  final _storage = const FlutterSecureStorage();

  PhoneAuthApi get phoneAuth => _apiClient.getPhoneAuthApi();
  EmailAuthApi get emailAuth => _apiClient.getEmailAuthApi();
  TokenApi get token => _apiClient.getTokenApi();
  SharingApi get sharing => _apiClient.getSharingApi();
  ContactsApi get contacts => _apiClient.getContactsApi();
  GroupsApi get groups => _apiClient.getGroupsApi();
  BusinessAccountsApi get business => _apiClient.getBusinessAccountsApi();
  ExtraIdsApi get extraIds => _apiClient.getExtraIdsApi();

  Map<String, String> _authHeader(String token) =>
      <String, String>{'Authorization': 'Bearer $token'};

  /// Sends a contact request to the user behind [targetMatrixId].
  /// [initialMessage] is an optional greeting (max 2000 chars) shown to the
  /// recipient before they decide. Stored plaintext, not E2EE.
  /// [extraId] is the suffix when the user dialled one of the target's Extra
  /// IDs: the target then sees that Extra ID's label; 404 once it's deleted.
  Future<OutgoingContactRequest> createContactRequest(
    String targetMatrixId, {
    String? initialMessage,
    int? extraId,
  }) async {
    final response = await authedRequest(
      (token) => contacts.createContactRequestContactsRequestsPost(
        contactRequestCreate: ContactRequestCreate(
          (b) => b
            ..targetMatrixId = targetMatrixId
            ..initialMessage = initialMessage
            ..extraId = extraId,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Requests sent to me, awaiting my decision.
  Future<BuiltList<IncomingContactRequest>> getIncomingContactRequests() async {
    final response = await authedRequest(
      (token) => contacts.listIncomingRequestsContactsRequestsIncomingGet(
        headers: _authHeader(token),
      ),
    );
    return response.data ?? BuiltList();
  }

  /// Requests I sent, with their current status.
  Future<BuiltList<OutgoingContactRequest>> getOutgoingContactRequests() async {
    final response = await authedRequest(
      (token) => contacts.listOutgoingRequestsContactsRequestsOutgoingGet(
        headers: _authHeader(token),
      ),
    );
    return response.data ?? BuiltList();
  }

  /// Accepts a pending incoming contact request, revealing my identity to
  /// the requester and opening messaging.
  Future<ContactSummary> acceptContactRequest(int requestId) async {
    final response = await authedRequest(
      (token) => contacts.acceptContactRequestContactsRequestsRequestIdAcceptPost(
        requestId: requestId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Declines a pending incoming contact request.
  Future<void> declineContactRequest(int requestId) => authedRequest(
    (token) => contacts.declineContactRequestContactsRequestsRequestIdDeclinePost(
      requestId: requestId,
      headers: _authHeader(token),
    ),
  );

  /// Blocks the requester of a pending incoming contact request.
  Future<void> blockContactRequest(int requestId) => authedRequest(
    (token) => contacts.blockContactRequestContactsRequestsRequestIdBlockPost(
      requestId: requestId,
      headers: _authHeader(token),
    ),
  );

  /// Resets a blocked request back to pending (only the blocker may call this).
  Future<void> unblockContactRequest(int requestId) => authedRequest(
    (token) =>
        contacts.unblockContactRequestContactsRequestsRequestIdUnblockPost(
      requestId: requestId,
      headers: _authHeader(token),
    ),
  );

  /// Removes an accepted two-way contact.
  Future<void> removeContact(String matrixUserId) => authedRequest(
    (token) => contacts.removeContactContactsMatrixUserIdDelete(
      matrixUserId: matrixUserId,
      headers: _authHeader(token),
    ),
  );

  /// Current user's Trustwork profile (includes BankID display name).
  Future<UserProfile> getMe() async {
    final response = await authedRequest(
      (accessToken) => token.getMeMeGet(headers: _authHeader(accessToken)),
    );
    return response.data!;
  }

  /// Accepted, two-way contacts.
  Future<BuiltList<ContactSummary>> getContacts() async {
    final response = await authedRequest(
      (token) => contacts.listContactsContactsGet(
        headers: _authHeader(token),
      ),
    );
    return response.data ?? BuiltList();
  }

  /// Groups I belong to or am invited to.
  Future<BuiltList<GroupSummary>> listGroups() async {
    final response = await authedRequest(
      (token) => groups.listGroupsGroupsGet(headers: _authHeader(token)),
    );
    return response.data ?? BuiltList();
  }

  /// Creates a group and invites [memberMxids]. The caller becomes admin.
  Future<GroupDetail> createGroup(String name, List<String> memberMxids) async {
    final response = await authedRequest(
      (token) => groups.createGroupGroupsPost(
        groupCreate: GroupCreate(
          (b) => b
            ..name = name
            ..memberMatrixIds = ListBuilder(memberMxids),
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Full group detail including the member list (joined/invited only).
  Future<GroupDetail> getGroupDetail(int groupId) async {
    final response = await authedRequest(
      (token) => groups.getGroupGroupsGroupIdGet(
        groupId: groupId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Preview shown to an invitee before joining (group name, admin, members).
  Future<GroupInvitePreview> getGroupInvitePreview(int groupId) async {
    final response = await authedRequest(
      (token) => groups.invitePreviewGroupsGroupIdInvitePreviewGet(
        groupId: groupId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Accepts a group invite.
  Future<GroupDetail> joinGroup(int groupId) async {
    final response = await authedRequest(
      (token) => groups.joinGroupGroupsGroupIdJoinPost(
        groupId: groupId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Declines a group invite.
  Future<void> declineGroup(int groupId) => authedRequest(
    (token) => groups.declineGroupGroupsGroupIdDeclinePost(
      groupId: groupId,
      headers: _authHeader(token),
    ),
  );

  /// Leaves a group I'm a member of.
  Future<void> leaveGroup(int groupId) => authedRequest(
    (token) => groups.leaveGroupGroupsGroupIdLeavePost(
      groupId: groupId,
      headers: _authHeader(token),
    ),
  );

  /// Deletes the group (admin only). Purges memberships, suggestions, and
  /// the Matrix room; contact edges gained by joining persist.
  Future<void> deleteGroup(int groupId) => authedRequest(
    (token) => groups.deleteGroupGroupsGroupIdDelete(
      groupId: groupId,
      headers: _authHeader(token),
    ),
  );

  /// Hands the group to another joined member (admin only).
  Future<GroupDetail> transferAdmin(
    int groupId,
    String newAdminMatrixUserId,
  ) async {
    final response = await authedRequest(
      (token) => groups.transferAdminGroupsGroupIdTransferAdminPost(
        groupId: groupId,
        groupAdminTransfer: GroupAdminTransfer(
          (b) => b.matrixUserId = newAdminMatrixUserId,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Renames the group (admin only); mirrored to the Matrix room name.
  Future<GroupDetail> renameGroup(int groupId, String name) async {
    final response = await authedRequest(
      (token) => groups.renameGroupGroupsGroupIdPatch(
        groupId: groupId,
        groupUpdate: GroupUpdate((b) => b.name = name),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Directly invites [mxid] into the group (admin only).
  Future<GroupDetail> addMember(int groupId, String mxid) async {
    final response = await authedRequest(
      (token) => groups.addMemberGroupsGroupIdMembersPost(
        groupId: groupId,
        memberSuggestionCreate: MemberSuggestionCreate(
          (b) => b..suggestedMatrixId = mxid,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Removes a member from the group (admin only).
  Future<void> removeMember(int groupId, String mxid) => authedRequest(
    (token) => groups.removeMemberGroupsGroupIdMembersMatrixUserIdDelete(
      groupId: groupId,
      matrixUserId: mxid,
      headers: _authHeader(token),
    ),
  );

  /// Pending member suggestions for the group (admin only).
  Future<BuiltList<MemberSuggestion>> listSuggestions(int groupId) async {
    final response = await authedRequest(
      (token) => groups.listSuggestionsGroupsGroupIdSuggestionsGet(
        groupId: groupId,
        headers: _authHeader(token),
      ),
    );
    return response.data ?? BuiltList();
  }

  /// Suggests [mxid] as a new member, for the admin to approve.
  Future<MemberSuggestion> suggestMember(
    int groupId,
    String mxid, {
    String? message,
  }) async {
    final response = await authedRequest(
      (token) => groups.suggestMemberGroupsGroupIdSuggestionsPost(
        groupId: groupId,
        memberSuggestionCreate: MemberSuggestionCreate(
          (b) => b
            ..suggestedMatrixId = mxid
            ..message = message,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Approves a suggestion and invites the suggested user (admin only).
  Future<GroupDetail> inviteSuggestion(int groupId, int suggestionId) async {
    final response = await authedRequest(
      (token) =>
          groups.inviteSuggestedGroupsGroupIdSuggestionsSuggestionIdInvitePost(
        groupId: groupId,
        suggestionId: suggestionId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Dismisses a suggestion without inviting (admin only).
  Future<void> dismissSuggestion(int groupId, int suggestionId) =>
      authedRequest(
        (token) => groups
            .dismissSuggestionGroupsGroupIdSuggestionsSuggestionIdDismissPost(
          groupId: groupId,
          suggestionId: suggestionId,
          headers: _authHeader(token),
        ),
      );

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await Future.wait([
      _storage.write(key: _keyAccessToken, value: accessToken),
      _storage.write(key: _keyRefreshToken, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() => _storage.read(key: _keyAccessToken);
  Future<String?> getRefreshToken() => _storage.read(key: _keyRefreshToken);

  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _keyAccessToken),
      _storage.delete(key: _keyRefreshToken),
      _storage.delete(key: _keyMatrixPassword),
    ]);
  }

  Future<void> saveMatrixPassword(String password) =>
      _storage.write(key: _keyMatrixPassword, value: password);

  Future<String?> getMatrixPassword() async {
    final stored = await _storage.read(key: _keyMatrixPassword);
    if (stored != null) return stored;
    return _fetchAndCacheMatrixPassword();
  }

  Future<String?> _fetchAndCacheMatrixPassword() async {
    try {
      final response = await authedRequest(
        (token) => _dio.get<Map<String, dynamic>>(
          '/me/matrix-password',
          options: Options(
            headers: <String, String>{'Authorization': 'Bearer $token'},
          ),
        ),
      );
      final password = response.data?['matrix_password'] as String?;
      if (password != null) await saveMatrixPassword(password);
      return password;
    } catch (_) {
      return null;
    }
  }

  // --- Business accounts -------------------------------------------------

  /// Business accounts I belong to (`myStatus: joined`) and my open
  /// invitations (`myStatus: invited`).
  Future<BuiltList<BusinessAccount>> listBusinessAccounts() async {
    final response = await authedRequest(
      (token) => business.listBusinessAccountsBusinessAccountsGet(
        headers: _authHeader(token),
      ),
    );
    return response.data ?? BuiltList();
  }

  Future<BusinessAccount> getBusinessAccount(int accountId) async {
    final response = await authedRequest(
      (token) => business.getBusinessAccountBusinessAccountsAccountIdGet(
        accountId: accountId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Looks a company up in the registry (ARES) by its IČO. Throws a
  /// [DioException] with `invalid_ico` (422), `company_not_found` (404) or
  /// `registry_unavailable` (503).
  Future<CompanyLookup> lookupCompany(String ico) async {
    final response = await authedRequest(
      (token) => business.lookupCompanyBusinessAccountsCompanyLookupGet(
        ico: ico,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Registers the company with IČO [ico]; the caller becomes its admin. The
  /// name comes from the registry and the account waits for the code sent to
  /// the company's Data Box (`pending_verification`). [authorized] is the
  /// user's "I am authorized to represent this company" confirmation; the
  /// server refuses `false`. [logoUrl] is the `mxc://` URI of an already
  /// uploaded logo.
  Future<BusinessAccount> createBusinessAccount({
    required String ico,
    required bool authorized,
    String? description,
    String? logoUrl,
  }) async {
    final response = await authedRequest(
      (token) => business.createBusinessAccountBusinessAccountsPost(
        businessAccountCreate: BusinessAccountCreate(
          (b) => b
            ..ico = ico
            ..description = description
            ..logoUrl = logoUrl
            ..authorized = authorized,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Confirms the account with the code from the company's Data Box.
  Future<BusinessAccount> verifyBusinessAccount(
    int accountId,
    String code,
  ) async {
    final response = await authedRequest(
      (token) =>
          business.verifyBusinessAccountBusinessAccountsAccountIdVerifyPost(
            accountId: accountId,
            businessVerifyCode: BusinessVerifyCode((b) => b..code = code),
            headers: _authHeader(token),
          ),
    );
    return response.data!;
  }

  /// Sends a new verification code (at most once per 10 minutes).
  Future<BusinessAccount> resendBusinessVerificationCode(int accountId) async {
    final response = await authedRequest(
      (token) => business
          .resendVerificationCodeBusinessAccountsAccountIdResendCodePost(
            accountId: accountId,
            headers: _authHeader(token),
          ),
    );
    return response.data!;
  }

  /// Admin edit, applied at once. Only the non-null arguments are sent;
  /// [removeDescription] and [removeLogo] send an explicit `null`, which
  /// clears the field. The name comes from the registry and can't be changed.
  Future<BusinessAccount> updateBusinessAccount(
    int accountId, {
    String? description,
    bool removeDescription = false,
    String? logoUrl,
    bool removeLogo = false,
  }) async {
    // Built by hand: the generated serializer leaves null fields out, and an
    // explicit null is how a field is cleared.
    final body = <String, Object?>{
      if (removeDescription)
        'description': null
      else
        'description': ?description,
      if (removeLogo) 'logo_url': null else 'logo_url': ?logoUrl,
    };
    final response = await authedRequest(
      (token) => _dio.patch<Object>(
        '/business-accounts/$accountId',
        data: body,
        options: Options(headers: _authHeader(token)),
      ),
    );
    return standardSerializers.deserialize(
          response.data,
          specifiedType: const FullType(BusinessAccount),
        )!
        as BusinessAccount;
  }

  /// Admin asks Trustwork to be sent the review link again for an older
  /// application that waits for staff review. 429 when asked too soon.
  Future<BusinessAccount> resendBusinessReviewRequest(int accountId) async {
    final response = await authedRequest(
      (token) => business
          .resendReviewRequestBusinessAccountsAccountIdReviewRequestPost(
            accountId: accountId,
            headers: _authHeader(token),
          ),
    );
    return response.data!;
  }

  /// Admin cancels the application or the whole account.
  Future<void> deleteBusinessAccount(int accountId) => authedRequest(
    (token) => business.deleteBusinessAccountBusinessAccountsAccountIdDelete(
      accountId: accountId,
      headers: _authHeader(token),
    ),
  );

  /// Switches into the account: what I send next carries the company.
  Future<BusinessAccount> activateBusinessAccount(int accountId) async {
    final response = await authedRequest(
      (token) =>
          business.activateBusinessAccountBusinessAccountsAccountIdActivatePost(
            accountId: accountId,
            headers: _authHeader(token),
          ),
    );
    return response.data!;
  }

  /// Switches back to the personal account.
  Future<void> deactivateBusinessAccount() => authedRequest(
    (token) => business.deactivateBusinessAccountBusinessAccountsDeactivatePost(
      headers: _authHeader(token),
    ),
  );

  Future<BusinessAccount> joinBusinessAccount(int accountId) async {
    final response = await authedRequest(
      (token) => business.joinBusinessAccountBusinessAccountsAccountIdJoinPost(
        accountId: accountId,
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  Future<void> declineBusinessAccount(int accountId) => authedRequest(
    (token) =>
        business.declineBusinessAccountBusinessAccountsAccountIdDeclinePost(
          accountId: accountId,
          headers: _authHeader(token),
        ),
  );

  Future<void> leaveBusinessAccount(int accountId) => authedRequest(
    (token) => business.leaveBusinessAccountBusinessAccountsAccountIdLeavePost(
      accountId: accountId,
      headers: _authHeader(token),
    ),
  );

  /// My Extra IDs (Trustwork number + 2-digit suffix), by number.
  Future<BuiltList<ExtraId>> listExtraIds() async {
    final response = await authedRequest(
      (token) => extraIds.listExtraIdsMeExtraIdsGet(headers: _authHeader(token)),
    );
    return response.data ?? BuiltList();
  }

  /// Generates a new Extra ID. [pictureUrl] is the `mxc://` URI of an already
  /// uploaded picture.
  Future<ExtraId> createExtraId({
    required String label,
    String? note,
    String? pictureUrl,
  }) async {
    final response = await authedRequest(
      (token) => extraIds.createExtraIdMeExtraIdsPost(
        extraIdCreate: ExtraIdCreate(
          (b) => b
            ..label = label
            ..note = note
            ..pictureUrl = pictureUrl,
        ),
        headers: _authHeader(token),
      ),
    );
    return response.data!;
  }

  /// Saves the whole form: [note] and [pictureUrl] null clear them.
  Future<ExtraId> updateExtraId(
    int id, {
    required String label,
    String? note,
    String? pictureUrl,
  }) async {
    // Built by hand: the generated serializer leaves null fields out, and an
    // explicit null is how the note / picture are cleared.
    final response = await authedRequest(
      (token) => _dio.patch<Object>(
        '/me/extra-ids/$id',
        data: <String, Object?>{
          'label': label,
          'note': note,
          'picture_url': pictureUrl,
        },
        options: Options(headers: _authHeader(token)),
      ),
    );
    return standardSerializers.deserialize(
          response.data,
          specifiedType: const FullType(ExtraId),
        )!
        as ExtraId;
  }

  /// Deletes an Extra ID: it can no longer be used to contact me.
  Future<void> deleteExtraId(int id) => authedRequest(
    (token) => extraIds.deleteExtraIdMeExtraIdsExtraIdDelete(
      extraId: id,
      headers: _authHeader(token),
    ),
  );

  /// Admin: joined members and pending invitees.
  Future<BuiltList<BusinessMember>> listBusinessMembers(int accountId) async {
    final response = await authedRequest(
      (token) =>
          business.listBusinessMembersBusinessAccountsAccountIdMembersGet(
            accountId: accountId,
            headers: _authHeader(token),
          ),
    );
    return response.data ?? BuiltList();
  }

  /// Admin invites the user behind [matrixUserId] as a regular user.
  Future<BusinessMember> inviteBusinessMember(
    int accountId,
    String matrixUserId,
  ) async {
    final response = await authedRequest(
      (token) =>
          business.inviteBusinessMemberBusinessAccountsAccountIdMembersPost(
            accountId: accountId,
            businessMemberInvite: BusinessMemberInvite(
              (b) => b.matrixUserId = matrixUserId,
            ),
            headers: _authHeader(token),
          ),
    );
    return response.data!;
  }

  /// Admin removes a member or cancels a pending invitation.
  Future<void> removeBusinessMember(
    int accountId,
    String matrixUserId,
  ) => authedRequest(
    (token) => business
        .removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete(
          accountId: accountId,
          matrixUserId: matrixUserId,
          headers: _authHeader(token),
        ),
  );

  /// Runs [call] with the current access token and retries once on 401 after
  /// refreshing. Throws [StateError] if the user is not authenticated and
  /// rethrows the original [DioException] if refresh fails or the retry still
  /// fails.
  Future<T> authedRequest<T>(Future<T> Function(String token) call) async {
    final accessToken = await getAccessToken();
    if (accessToken == null) {
      _authExpiredController.add(null);
      throw StateError('Not authenticated');
    }
    try {
      return await call(accessToken);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      final refreshed = await _refreshAccessToken();
      if (refreshed == null) rethrow;
      return await call(refreshed);
    }
  }

  /// Validates stored tokens at app start.
  ///
  /// If the access token is absent and [requireAuth] is true (user has
  /// previously onboarded), fires [onAuthExpired] so the app redirects to
  /// re-authentication. If the access token exists but is expired, silently
  /// attempts a refresh — which fires [onAuthExpired] on its own if the refresh
  /// token is also rejected by the server.
  Future<void> checkAuthOnStartup({bool requireAuth = false}) async {
    final accessToken = await getAccessToken();
    if (accessToken == null) {
      if (requireAuth) _authExpiredController.add(null);
      return;
    }
    if (_isJwtExpired(accessToken)) {
      await _refreshAccessToken();
    }
  }

  bool _isJwtExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = base64Url.decode(base64Url.normalize(parts[1]));
      final claims =
          jsonDecode(utf8.decode(payload)) as Map<String, dynamic>;
      final exp = claims['exp'];
      if (exp is! int) return false;
      return DateTime.fromMillisecondsSinceEpoch(exp * 1000)
          .isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }

  // Deduplicates concurrent refresh calls so only one hits the server at a
  // time. Rotating refresh tokens mean a second concurrent call with the old
  // token would be rejected — both callers share the same Future instead.
  Future<String?>? _refreshFuture;

  Future<String?> _refreshAccessToken() {
    return _refreshFuture ??= _doRefresh().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<String?> _doRefresh() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) {
        _authExpiredController.add(null);
        return null;
      }
      final response = await token.refreshTokenAuthRefreshPost(
        refreshRequest: RefreshRequest((b) => b..refreshToken = refreshToken),
      );
      final tokens = response.data;
      if (tokens == null) return null;
      await saveTokens(tokens.accessToken, tokens.refreshToken);
      debugPrint('[TW-API] Access token refreshed');
      return tokens.accessToken;
    } on DioException catch (e) {
      debugPrint(
        '[TW-API] Refresh failed (${e.response?.statusCode}): ${e.message}',
      );
      if (e.response?.statusCode == 401) {
        await clearTokens();
        if (_errorDetail(e) == sessionReplacedDetail) {
          _sessionReplacedController.add(null);
        }
        _authExpiredController.add(null);
      }
      return null;
    } catch (e) {
      debugPrint('[TW-API] Refresh failed: $e');
      return null;
    }
  }

  static String? _errorDetail(DioException e) {
    final data = e.response?.data;
    return data is Map ? data['detail'] as String? : null;
  }

  /// Ends this phone's Trustwork session on the server (best-effort) and
  /// clears the stored tokens. Call before logging out of Matrix.
  Future<void> logout() async {
    final accessToken = await getAccessToken();
    if (accessToken != null) {
      try {
        await token.logoutAuthLogoutPost(headers: _authHeader(accessToken));
      } catch (e) {
        debugPrint('[TW-API] Logout request failed: $e');
      }
    }
    await clearTokens();
  }

  /// Called when the Matrix client logged out without the user asking — most
  /// likely because the user signed in on another phone and the middleware
  /// deleted this device. Asks the middleware why: a `session_replaced`
  /// refresh fires [onSessionReplaced]. Either way the Trustwork tokens are
  /// gone afterwards, since they are useless without the Matrix session.
  Future<void> handleMatrixLoggedOut() async {
    if (await getRefreshToken() == null) return;
    final refreshed = await _refreshAccessToken();
    if (refreshed != null) await logout();
  }

  AuthApi get auth => _apiClient.getAuthApi();

  /// Calls POST /auth/email/verify. Extracts the AuthResponse plus the Matrix
  /// access token (login_token) and device ID (matrix_device_id).
  Future<({AuthResponse authResponse, String? loginToken, String? deviceId})>
  emailVerify({
    required String email,
    required String code,
    String? phone,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/email/verify',
      data: <String, dynamic>{
        'email': email,
        'code': code,
        'phone': ?phone,
      },
    );
    final data = response.data!;
    final authResponse = standardSerializers.deserialize(
      data,
      specifiedType: const FullType(AuthResponse),
    ) as AuthResponse;
    final loginToken = data['login_token'] as String?;
    final deviceId = data['matrix_device_id'] as String?;
    return (authResponse: authResponse, loginToken: loginToken, deviceId: deviceId);
  }

  /// Calls POST /auth/email/login. Extracts the AuthResponse plus the Matrix
  /// access token (login_token) and device ID (matrix_device_id).
  Future<({AuthResponse authResponse, String? loginToken, String? deviceId})>
  emailLogin({
    required String email,
    required String code,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/email/login',
      data: <String, dynamic>{'email': email, 'code': code},
    );
    final data = response.data!;
    final authResponse = standardSerializers.deserialize(
      data,
      specifiedType: const FullType(AuthResponse),
    ) as AuthResponse;
    final loginToken = data['login_token'] as String?;
    final deviceId = data['matrix_device_id'] as String?;
    return (authResponse: authResponse, loginToken: loginToken, deviceId: deviceId);
  }

  /// Calls GET /auth/bankid/start with the stored access token.
  /// Returns the authorization_url to open in the browser.
  Future<({String authorizationUrl, String state})> bankIdStart() async {
    final accessToken = await getAccessToken();
    final response = await _dio.get<Map<String, dynamic>>(
      '/auth/bankid/start',
      options: Options(
        headers: <String, String>{'Authorization': 'Bearer $accessToken'},
      ),
    );
    final data = response.data!;
    return (
      authorizationUrl: data['authorization_url'] as String,
      state: data['state'] as String,
    );
  }

  /// Calls GET /auth/bankid/callback?code=...&state=... and returns AuthResponse.
  Future<AuthResponse> bankIdCallback({
    required String code,
    required String state,
  }) async {
    final response = await _dio.get<Object>(
      '/auth/bankid/callback',
      queryParameters: <String, String>{'code': code, 'state': state},
    );
    return standardSerializers.deserialize(
          response.data,
          specifiedType: const FullType(AuthResponse),
        ) as AuthResponse;
  }

  /// Extracts a user-friendly message from a DioException and logs the full
  /// details so the complete response body is visible in Logcat.
  static String friendlyError(DioException e) {
    final isRedacted = _RedactingLogInterceptor._isRedacted(
      e.requestOptions.uri,
    );
    debugPrint('[TW-API] ERROR ${e.response?.statusCode}: ${e.message}');
    if (isRedacted) {
      debugPrint('[TW-API] Response body: <redacted>');
    } else {
      debugPrint('[TW-API] Response body: ${e.response?.data}');
    }
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map) return first['msg']?.toString() ?? e.message ?? 'Error';
      }
    }
    return e.message ?? 'Something went wrong. Please try again.';
  }
}

/// Drop-in for [LogInterceptor] that redacts request/response bodies for
/// `/data-sharing/*` paths. The approve endpoint mints a short-lived fetch
/// token and the fetch endpoint returns verified personal data — neither
/// should land in logcat verbatim. URL, method, and status code are still
/// logged so failures stay diagnosable.
class _RedactingLogInterceptor extends Interceptor {
  static const _prefix = '[TW-API]';
  static const _redactedPaths = ['/data-sharing/'];

  static bool _isRedacted(Uri uri) {
    final path = uri.path;
    for (final p in _redactedPaths) {
      if (path.contains(p)) return true;
    }
    return false;
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    final redacted = _isRedacted(options.uri);
    debugPrint('$_prefix *** Request ***');
    debugPrint('$_prefix uri: ${options.uri}');
    debugPrint('$_prefix method: ${options.method}');
    if (options.data != null) {
      if (redacted) {
        debugPrint('$_prefix data: <redacted>');
      } else {
        debugPrint('$_prefix data: ${options.data}');
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final redacted = _isRedacted(response.requestOptions.uri);
    debugPrint('$_prefix *** Response ***');
    debugPrint('$_prefix uri: ${response.realUri}');
    debugPrint('$_prefix statusCode: ${response.statusCode}');
    if (redacted) {
      debugPrint('$_prefix body: <redacted>');
    } else {
      debugPrint('$_prefix body: ${response.data}');
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final redacted = _isRedacted(err.requestOptions.uri);
    debugPrint('$_prefix *** DioException ***');
    debugPrint('$_prefix uri: ${err.requestOptions.uri}');
    debugPrint('$_prefix message: ${err.message}');
    if (err.response != null) {
      debugPrint('$_prefix statusCode: ${err.response!.statusCode}');
      if (redacted) {
        debugPrint('$_prefix body: <redacted>');
      } else {
        debugPrint('$_prefix body: ${err.response!.data}');
      }
    }
    handler.next(err);
  }
}
