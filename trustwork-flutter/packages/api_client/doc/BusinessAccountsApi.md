# api_client.api.BusinessAccountsApi

## Load the API package
```dart
import 'package:api_client/api.dart';
```

All URIs are relative to *http://localhost*

Method | HTTP request | Description
------------- | ------------- | -------------
[**activateBusinessAccountBusinessAccountsAccountIdActivatePost**](BusinessAccountsApi.md#activatebusinessaccountbusinessaccountsaccountidactivatepost) | **POST** /business-accounts/{account_id}/activate | Activate Business Account
[**createBusinessAccountBusinessAccountsPost**](BusinessAccountsApi.md#createbusinessaccountbusinessaccountspost) | **POST** /business-accounts | Create Business Account
[**deactivateBusinessAccountBusinessAccountsDeactivatePost**](BusinessAccountsApi.md#deactivatebusinessaccountbusinessaccountsdeactivatepost) | **POST** /business-accounts/deactivate | Deactivate Business Account
[**declineBusinessAccountBusinessAccountsAccountIdDeclinePost**](BusinessAccountsApi.md#declinebusinessaccountbusinessaccountsaccountiddeclinepost) | **POST** /business-accounts/{account_id}/decline | Decline Business Account
[**deleteBusinessAccountBusinessAccountsAccountIdDelete**](BusinessAccountsApi.md#deletebusinessaccountbusinessaccountsaccountiddelete) | **DELETE** /business-accounts/{account_id} | Delete Business Account
[**getBusinessAccountBusinessAccountsAccountIdGet**](BusinessAccountsApi.md#getbusinessaccountbusinessaccountsaccountidget) | **GET** /business-accounts/{account_id} | Get Business Account
[**inviteBusinessMemberBusinessAccountsAccountIdMembersPost**](BusinessAccountsApi.md#invitebusinessmemberbusinessaccountsaccountidmemberspost) | **POST** /business-accounts/{account_id}/members | Invite Business Member
[**joinBusinessAccountBusinessAccountsAccountIdJoinPost**](BusinessAccountsApi.md#joinbusinessaccountbusinessaccountsaccountidjoinpost) | **POST** /business-accounts/{account_id}/join | Join Business Account
[**leaveBusinessAccountBusinessAccountsAccountIdLeavePost**](BusinessAccountsApi.md#leavebusinessaccountbusinessaccountsaccountidleavepost) | **POST** /business-accounts/{account_id}/leave | Leave Business Account
[**listBusinessAccountsBusinessAccountsGet**](BusinessAccountsApi.md#listbusinessaccountsbusinessaccountsget) | **GET** /business-accounts | List Business Accounts
[**listBusinessMembersBusinessAccountsAccountIdMembersGet**](BusinessAccountsApi.md#listbusinessmembersbusinessaccountsaccountidmembersget) | **GET** /business-accounts/{account_id}/members | List Business Members
[**removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete**](BusinessAccountsApi.md#removebusinessmemberbusinessaccountsaccountidmembersmatrixuseriddelete) | **DELETE** /business-accounts/{account_id}/members/{matrix_user_id} | Remove Business Member
[**resendReviewRequestBusinessAccountsAccountIdReviewRequestPost**](BusinessAccountsApi.md#resendreviewrequestbusinessaccountsaccountidreviewrequestpost) | **POST** /business-accounts/{account_id}/review-request | Resend Review Request
[**updateBusinessAccountBusinessAccountsAccountIdPatch**](BusinessAccountsApi.md#updatebusinessaccountbusinessaccountsaccountidpatch) | **PATCH** /business-accounts/{account_id} | Update Business Account


# **activateBusinessAccountBusinessAccountsAccountIdActivatePost**
> BusinessAccount activateBusinessAccountBusinessAccountsAccountIdActivatePost(accountId)

Activate Business Account

Switch into this account: what I send next carries the company's identity.  Requires a joined membership in an approved account.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    final response = api.activateBusinessAccountBusinessAccountsAccountIdActivatePost(accountId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->activateBusinessAccountBusinessAccountsAccountIdActivatePost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createBusinessAccountBusinessAccountsPost**
> BusinessAccount createBusinessAccountBusinessAccountsPost(businessAccountCreate)

Create Business Account

Submit a business account for approval. The creator becomes its admin.  The account starts `pending`: Trustwork staff get an email with a review link, and the account can't be switched into or have members until approved.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final BusinessAccountCreate businessAccountCreate = ; // BusinessAccountCreate | 

try {
    final response = api.createBusinessAccountBusinessAccountsPost(businessAccountCreate);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->createBusinessAccountBusinessAccountsPost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **businessAccountCreate** | [**BusinessAccountCreate**](BusinessAccountCreate.md)|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deactivateBusinessAccountBusinessAccountsDeactivatePost**
> deactivateBusinessAccountBusinessAccountsDeactivatePost()

Deactivate Business Account

Switch back to my personal account. Idempotent.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();

try {
    api.deactivateBusinessAccountBusinessAccountsDeactivatePost();
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->deactivateBusinessAccountBusinessAccountsDeactivatePost: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **declineBusinessAccountBusinessAccountsAccountIdDeclinePost**
> declineBusinessAccountBusinessAccountsAccountIdDeclinePost(accountId)

Decline Business Account

Decline an invitation.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    api.declineBusinessAccountBusinessAccountsAccountIdDeclinePost(accountId);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->declineBusinessAccountBusinessAccountsAccountIdDeclinePost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteBusinessAccountBusinessAccountsAccountIdDelete**
> deleteBusinessAccountBusinessAccountsAccountIdDelete(accountId)

Delete Business Account

Admin cancels the application (while pending) or the whole account.  Memberships go with it, everyone acting for it is switched back to personal, and contacts made on its behalf become ordinary contacts.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    api.deleteBusinessAccountBusinessAccountsAccountIdDelete(accountId);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->deleteBusinessAccountBusinessAccountsAccountIdDelete: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getBusinessAccountBusinessAccountsAccountIdGet**
> BusinessAccount getBusinessAccountBusinessAccountsAccountIdGet(accountId)

Get Business Account

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    final response = api.getBusinessAccountBusinessAccountsAccountIdGet(accountId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->getBusinessAccountBusinessAccountsAccountIdGet: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **inviteBusinessMemberBusinessAccountsAccountIdMembersPost**
> BusinessMember inviteBusinessMemberBusinessAccountsAccountIdMembersPost(accountId, businessMemberInvite)

Invite Business Member

Admin invites a Trustwork user (by Matrix ID) as a regular user.  The invitee gets a `com.trustwork.business_invite` card and decides via `join` / `decline`. 409 if they are already invited or a member.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 
final BusinessMemberInvite businessMemberInvite = ; // BusinessMemberInvite | 

try {
    final response = api.inviteBusinessMemberBusinessAccountsAccountIdMembersPost(accountId, businessMemberInvite);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->inviteBusinessMemberBusinessAccountsAccountIdMembersPost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 
 **businessMemberInvite** | [**BusinessMemberInvite**](BusinessMemberInvite.md)|  | 

### Return type

[**BusinessMember**](BusinessMember.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **joinBusinessAccountBusinessAccountsAccountIdJoinPost**
> BusinessAccount joinBusinessAccountBusinessAccountsAccountIdJoinPost(accountId)

Join Business Account

Accept an invitation.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    final response = api.joinBusinessAccountBusinessAccountsAccountIdJoinPost(accountId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->joinBusinessAccountBusinessAccountsAccountIdJoinPost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **leaveBusinessAccountBusinessAccountsAccountIdLeavePost**
> leaveBusinessAccountBusinessAccountsAccountIdLeavePost(accountId)

Leave Business Account

Leave an account I joined. The admin can't leave — they cancel the account (or, later, transfer the admin role) instead.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    api.leaveBusinessAccountBusinessAccountsAccountIdLeavePost(accountId);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->leaveBusinessAccountBusinessAccountsAccountIdLeavePost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listBusinessAccountsBusinessAccountsGet**
> BuiltList<BusinessAccount> listBusinessAccountsBusinessAccountsGet()

List Business Accounts

Accounts I belong to (`my_status: joined`) and my open invitations (`invited`).

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();

try {
    final response = api.listBusinessAccountsBusinessAccountsGet();
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->listBusinessAccountsBusinessAccountsGet: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**BuiltList&lt;BusinessAccount&gt;**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listBusinessMembersBusinessAccountsAccountIdMembersGet**
> BuiltList<BusinessMember> listBusinessMembersBusinessAccountsAccountIdMembersGet(accountId)

List Business Members

Admin: joined members and pending invitees.  A joined member's name is shown (joining discloses it to the account). A pending invitee's name is shown only when the admin already knows them as an accepted contact; otherwise the admin sees just the Trustwork ID.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    final response = api.listBusinessMembersBusinessAccountsAccountIdMembersGet(accountId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->listBusinessMembersBusinessAccountsAccountIdMembersGet: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

[**BuiltList&lt;BusinessMember&gt;**](BusinessMember.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete**
> removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete(accountId, matrixUserId)

Remove Business Member

Admin removes a member or cancels a pending invitation.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 
final String matrixUserId = matrixUserId_example; // String | 

try {
    api.removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete(accountId, matrixUserId);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->removeBusinessMemberBusinessAccountsAccountIdMembersMatrixUserIdDelete: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 
 **matrixUserId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **resendReviewRequestBusinessAccountsAccountIdReviewRequestPost**
> BusinessAccount resendReviewRequestBusinessAccountsAccountIdReviewRequestPost(accountId)

Resend Review Request

Admin asks for the review link to be sent to Trustwork again.  For an application (or a staged change) that seems stuck. Issues a fresh link — the previous one stops working. 409 when nothing is waiting for review, 429 within 10 minutes of the last request.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 

try {
    final response = api.resendReviewRequestBusinessAccountsAccountIdReviewRequestPost(accountId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->resendReviewRequestBusinessAccountsAccountIdReviewRequestPost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateBusinessAccountBusinessAccountsAccountIdPatch**
> BusinessAccount updateBusinessAccountBusinessAccountsAccountIdPatch(accountId, businessAccountUpdate)

Update Business Account

Admin edits the name, claim or logo. Only fields present in the body change.  An account that is not approved (yet) changes right away — the reviewer sees the current values on the review page. An **approved** account does not: the edit is staged as `pending_changes`, staff get a new review link, and what others see stays the approved name/claim/logo until the change is approved. Editing back to the approved values drops the staged change.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getBusinessAccountsApi();
final int accountId = 56; // int | 
final BusinessAccountUpdate businessAccountUpdate = ; // BusinessAccountUpdate | 

try {
    final response = api.updateBusinessAccountBusinessAccountsAccountIdPatch(accountId, businessAccountUpdate);
    print(response);
} on DioException catch (e) {
    print('Exception when calling BusinessAccountsApi->updateBusinessAccountBusinessAccountsAccountIdPatch: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **accountId** | **int**|  | 
 **businessAccountUpdate** | [**BusinessAccountUpdate**](BusinessAccountUpdate.md)|  | 

### Return type

[**BusinessAccount**](BusinessAccount.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

