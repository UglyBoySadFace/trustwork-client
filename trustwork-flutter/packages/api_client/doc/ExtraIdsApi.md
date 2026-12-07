# api_client.api.ExtraIdsApi

## Load the API package
```dart
import 'package:api_client/api.dart';
```

All URIs are relative to *http://localhost*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createExtraIdMeExtraIdsPost**](ExtraIdsApi.md#createextraidmeextraidspost) | **POST** /me/extra-ids | Create Extra Id
[**deleteExtraIdMeExtraIdsExtraIdDelete**](ExtraIdsApi.md#deleteextraidmeextraidsextraiddelete) | **DELETE** /me/extra-ids/{extra_id} | Delete Extra Id
[**listExtraIdsMeExtraIdsGet**](ExtraIdsApi.md#listextraidsmeextraidsget) | **GET** /me/extra-ids | List Extra Ids
[**updateExtraIdMeExtraIdsExtraIdPatch**](ExtraIdsApi.md#updateextraidmeextraidsextraidpatch) | **PATCH** /me/extra-ids/{extra_id} | Update Extra Id


# **createExtraIdMeExtraIdsPost**
> ExtraId createExtraIdMeExtraIdsPost(extraIdCreate)

Create Extra Id

Generate a new Extra ID.  It gets the lowest number that has never been used, so a number handed out for one purpose is not reused for another while fresh ones remain. Once all 99 have been used, the lowest number with no live Extra ID is recycled — as a new row, so requests stamped with the deleted one keep their label.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getExtraIdsApi();
final ExtraIdCreate extraIdCreate = ; // ExtraIdCreate | 

try {
    final response = api.createExtraIdMeExtraIdsPost(extraIdCreate);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ExtraIdsApi->createExtraIdMeExtraIdsPost: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **extraIdCreate** | [**ExtraIdCreate**](ExtraIdCreate.md)|  | 

### Return type

[**ExtraId**](ExtraId.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteExtraIdMeExtraIdsExtraIdDelete**
> deleteExtraIdMeExtraIdsExtraIdDelete(extraId)

Delete Extra Id

Delete an Extra ID: it can no longer be used to contact the user.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getExtraIdsApi();
final int extraId = 56; // int | 

try {
    api.deleteExtraIdMeExtraIdsExtraIdDelete(extraId);
} on DioException catch (e) {
    print('Exception when calling ExtraIdsApi->deleteExtraIdMeExtraIdsExtraIdDelete: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **extraId** | **int**|  | 

### Return type

void (empty response body)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listExtraIdsMeExtraIdsGet**
> BuiltList<ExtraId> listExtraIdsMeExtraIdsGet()

List Extra Ids

The current user's Extra IDs, by number.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getExtraIdsApi();

try {
    final response = api.listExtraIdsMeExtraIdsGet();
    print(response);
} on DioException catch (e) {
    print('Exception when calling ExtraIdsApi->listExtraIdsMeExtraIdsGet: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**BuiltList&lt;ExtraId&gt;**](ExtraId.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateExtraIdMeExtraIdsExtraIdPatch**
> ExtraId updateExtraIdMeExtraIdsExtraIdPatch(extraId, extraIdUpdate)

Update Extra Id

Edit the label, note or picture. Fields left out of the body stay as they are.

### Example
```dart
import 'package:api_client/api.dart';
// TODO Configure OAuth2 access token for authorization: OAuth2PasswordBearer
//defaultApiClient.getAuthentication<OAuth>('OAuth2PasswordBearer').accessToken = 'YOUR_ACCESS_TOKEN';

final api = ApiClient().getExtraIdsApi();
final int extraId = 56; // int | 
final ExtraIdUpdate extraIdUpdate = ; // ExtraIdUpdate | 

try {
    final response = api.updateExtraIdMeExtraIdsExtraIdPatch(extraId, extraIdUpdate);
    print(response);
} on DioException catch (e) {
    print('Exception when calling ExtraIdsApi->updateExtraIdMeExtraIdsExtraIdPatch: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **extraId** | **int**|  | 
 **extraIdUpdate** | [**ExtraIdUpdate**](ExtraIdUpdate.md)|  | 

### Return type

[**ExtraId**](ExtraId.md)

### Authorization

[OAuth2PasswordBearer](../README.md#OAuth2PasswordBearer)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

