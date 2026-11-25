import 'package:test/test.dart';
import 'package:api_client/api_client.dart';


/// tests for BusinessAccountsApi
void main() {
  final instance = ApiClient().getBusinessAccountsApi();

  group(BusinessAccountsApi, () {
    // Activate Business Account
    //
    // Switch into this account: what I send next carries the company's identity.  Requires a joined membership in an approved account.
    //
    //Future<BusinessAccount> activateBusinessAccountBusinessAccountsAccountIdActivatePost(int accountId) async
    test('test activateBusinessAccountBusinessAccountsAccountIdActivatePost', () async {
      // TODO
    });

    // Create Business Account
    //
    // Submit a business account for approval. The creator becomes its admin.  The account starts `pending`: Trustwork staff get an email with a review link, and the account can't be switched into or have members until approved.
    //
    //Future<BusinessAccount> createBusinessAccountBusinessAccountsPost(BusinessAccountCreate businessAccountCreate) async
    test('test createBusinessAccountBusinessAccountsPost', () async {
      // TODO
    });

    // Deactivate Business Account
    //
    // Switch back to my personal account. Idempotent.
    //
    //Future deactivateBusinessAccountBusinessAccountsDeactivatePost() async
    test('test deactivateBusinessAccountBusinessAccountsDeactivatePost', () async {
      // TODO
    });

    // Decline Business Account
    //
    // Decline an invitation.
    //
    //Future declineBusinessAccountBusinessAccountsAccountIdDeclinePost(int accountId) async
    test('test declineBusinessAccountBusinessAccountsAccountIdDeclinePost', () async {
      // TODO
    });

    // Delete Business Account
    //
    // Admin cancels the application (while pending) or the whole account.  Memberships go with it, everyone acting for it is switched back to personal, and contacts made on its behalf become ordinary contacts.
    //
    //Future deleteBusinessAccountBusinessAccountsAccountIdDelete(int accountId) async
    test('test deleteBusinessAccountBusinessAccountsAccountIdDelete', () async {
      // TODO
    });

    // Get Business Account
    //
    //Future<BusinessAccount> getBusinessAccountBusinessAccountsAccountIdGet(int accountId) async
    test('test getBusinessAccountBusinessAccountsAccountIdGet', () async {
      // TODO
    });

    // Invite Business Member
    //
    // Admin invites a Trustwork user (by Matrix ID) as a regular user.  The invitee gets a `com.trustwork.business_invite` card and decides via `join` / `decline`. 409 if they are already invited or a member.
    //
    //Future<BusinessMember> inviteBusinessMemberBusinessAccountsAccountIdMembersPost(int accountId, BusinessMemberInvite businessMemberInvite) async
    test('test inviteBusinessMemberBusinessAccountsAccountIdMembersPost', () async {
      // TODO
    });

    // Join Business Account
    //
    // Accept an invitation.
    //
    //Future<BusinessAccount> joinBusinessAccountBusinessAccountsAccountIdJoinPost(int accountId) async
    test('test joinBusinessAccountBusinessAccountsAccountIdJoinPost', () async {
      // TODO
    });

    // Leave Business Account
    //
    // Leave an account I joined. The admin can't leave — they cancel the account (or, later, transfer the admin role) instead.
    //
    //Future leaveBusinessAccountBusinessAccountsAccountIdLeavePost(int accountId) async
    test('test leaveBusinessAccountBusinessAccountsAccountIdLeavePost', () async {
      // TODO
    });

    // List Business Accounts
    //
    // Accounts I belong to (`my_status: joined`) and my open invitations (`invited`).
    //
    //Future<BuiltList<BusinessAccount>> listBusinessAccountsBusinessAccountsGet() async
    test('test listBusinessAccountsBusinessAccountsGet', () async {
      // TODO
    });

    // List Business Members
    //
    // Admin: joined members and pending invitees.  A joined member's name is shown (joining discloses it to the account). A pending invitee's name is shown only when the admin already knows them as an accepted contact; otherwise the admin sees just the Trustwork ID.
    //
    //Future<BuiltList<BusinessMember>> listBusinessMembersBusinessAccountsAccountIdMembersGet(int accountId) async
    test('test listBusinessMembersBusinessAccountsAccountIdMembersGet', () async {
      // TODO
    });

    // Remove Business Member
    //
    // Admin removes a member or cancels a pending invitation.
    //
    //Future removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete(int accountId, String matrixUserId) async
    test('test removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete', () async {
      // TODO
    });

    // Update Business Account
    //
    // Admin edits the name, claim or logo. Only fields present in the body change.
    //
    //Future<BusinessAccount> updateBusinessAccountBusinessAccountsAccountIdPatch(int accountId, BusinessAccountUpdate businessAccountUpdate) async
    test('test updateBusinessAccountBusinessAccountsAccountIdPatch', () async {
      // TODO
    });

  });
}
