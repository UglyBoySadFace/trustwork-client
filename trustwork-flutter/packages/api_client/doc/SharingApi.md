# api_client.api.SharingApi

## Load the API package
```dart
import 'package:api_client/api.dart';
```

All URIs are relative to *http://localhost*

Method | HTTP request | Description
------------- | ------------- | -------------
[**approveDataRequestDataSharingApprovePost**](SharingApi.md#approvedatarequestdatasharingapprovepost) | **POST** /data-sharing/approve | Approve Data Request
[**deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete**](SharingApi.md#deletecontactsharingpreferencesmesharingpreferencescontactsmatrixuseriddelete) | **DELETE** /me/sharing-preferences/contacts/{matrix_user_id} | Delete Contact Sharing Preferences
[**fetchSharedDataDataSharingFetchGet**](SharingApi.md#fetchshareddatadatasharingfetchget) | **GET** /data-sharing/fetch | Fetch Shared Data
[**getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet**](SharingApi.md#getcontactsharingpreferencesmesharingpreferencescontactsmatrixuseridget) | **GET** /me/sharing-preferences/contacts/{matrix_user_id} | Get Contact Sharing Preferences
[**getSharingPreferencesMeSharingPreferencesGet**](SharingApi.md#getsharingpreferencesmesharingpreferencesget) | **GET** /me/sharing-preferences | Get Sharing Preferences
[**listContactSharingPreferencesMeSharingPreferencesContactsGet**](SharingApi.md#listcontactsharingpreferencesmesharingpreferencescontactsget) | **GET** /me/sharing-preferences/contacts | List Contact Sharing Preferences
[**updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut**](SharingApi.md#updatecontactsharingpreferencesmesharingpreferencescontactsmatrixuseridput) | **PUT** /me/sharing-preferences/contacts/{matrix_user_id} | Update Contact Sharing Preferences
[**updateSharingPreferencesMeSharingPreferencesPut**](SharingApi.md#updatesharingpreferencesmesharingpreferencesput) | **PUT** /me/sharing-preferences | Update Sharing Preferences


# **approveDataRequestDataSharingApprovePost**
> DataSharingApproveResponse approveDataRequestDataSharingApprovePost(dataSharingApproveRequest)

Approve Data Request

Caller approves a data request from the callee. Returns a short-lived token.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final DataSharingApproveRequest dataSharingApproveRequest = ; // DataSharingApproveRequest | 

try {
    final response = api.approveDataRequestDataSharingApprovePost(dataSharingApproveRequest);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->approveDataRequestDataSharingApprovePost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **dataSharingApproveRequest** | [**DataSharingApproveRequest**](DataSharingApproveRequest.md)|  | 

### Return type

[**DataSharingApproveResponse**](DataSharingApproveResponse.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete**
> deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete(matrixUserId)

Delete Contact Sharing Preferences

Remove the override for one contact — they fall back to the global defaults. Idempotent.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final String matrixUserId = matrixUserId_example; // String | 

try {
    api.deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete(matrixUserId);
} on DioException catch (e) {
    print('Exception when calling SharingApi->deleteContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdDelete: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **matrixUserId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **fetchSharedDataDataSharingFetchGet**
> SharedData fetchSharedDataDataSharingFetchGet(token)

Fetch Shared Data

Callee fetches approved data. Requires both the token and the callee's JWT.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final String token = token_example; // String | 

try {
    final response = api.fetchSharedDataDataSharingFetchGet(token);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->fetchSharedDataDataSharingFetchGet: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **token** | **String**|  | 

### Return type

[**SharedData**](SharedData.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet**
> ContactSharingPreferences getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet(matrixUserId)

Get Contact Sharing Preferences

Effective preferences for one contact: the override if set, else the global defaults.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final String matrixUserId = matrixUserId_example; // String | 

try {
    final response = api.getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet(matrixUserId);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->getContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdGet: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **matrixUserId** | **String**|  | 

### Return type

[**ContactSharingPreferences**](ContactSharingPreferences.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getSharingPreferencesMeSharingPreferencesGet**
> SharingPreferences getSharingPreferencesMeSharingPreferencesGet()

Get Sharing Preferences

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();

try {
    final response = api.getSharingPreferencesMeSharingPreferencesGet();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->getSharingPreferencesMeSharingPreferencesGet: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**SharingPreferences**](SharingPreferences.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listContactSharingPreferencesMeSharingPreferencesContactsGet**
> BuiltList<ContactSharingPreferences> listContactSharingPreferencesMeSharingPreferencesContactsGet()

List Contact Sharing Preferences

Contacts the current user has a per-contact override for (contacts without one use the defaults).

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();

try {
    final response = api.listContactSharingPreferencesMeSharingPreferencesContactsGet();
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->listContactSharingPreferencesMeSharingPreferencesContactsGet: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**BuiltList&lt;ContactSharingPreferences&gt;**](ContactSharingPreferences.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut**
> ContactSharingPreferences updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut(matrixUserId, sharingPreferences)

Update Contact Sharing Preferences

Create or replace the override for one contact.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final String matrixUserId = matrixUserId_example; // String | 
final SharingPreferences sharingPreferences = ; // SharingPreferences | 

try {
    final response = api.updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut(matrixUserId, sharingPreferences);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->updateContactSharingPreferencesMeSharingPreferencesContactsMatrixUserIdPut: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **matrixUserId** | **String**|  | 
 **sharingPreferences** | [**SharingPreferences**](SharingPreferences.md)|  | 

### Return type

[**ContactSharingPreferences**](ContactSharingPreferences.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateSharingPreferencesMeSharingPreferencesPut**
> SharingPreferences updateSharingPreferencesMeSharingPreferencesPut(sharingPreferences)

Update Sharing Preferences

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getSharingApi();
final SharingPreferences sharingPreferences = ; // SharingPreferences | 

try {
    final response = api.updateSharingPreferencesMeSharingPreferencesPut(sharingPreferences);
    print(response);
} on DioException catch (e) {
    print('Exception when calling SharingApi->updateSharingPreferencesMeSharingPreferencesPut: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **sharingPreferences** | [**SharingPreferences**](SharingPreferences.md)|  | 

### Return type

[**SharingPreferences**](SharingPreferences.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

