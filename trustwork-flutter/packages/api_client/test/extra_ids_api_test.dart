import 'package:test/test.dart';
import 'package:api_client/api_client.dart';


/// tests for ExtraIdsApi
void main() {
  final instance = ApiClient().getExtraIdsApi();

  group(ExtraIdsApi, () {
    // Create Extra Id
    //
    // Generate a new Extra ID.  It gets the lowest number that has never been used, so a number handed out for one purpose is not reused for another while fresh ones remain. Once all 99 have been used, the lowest number with no live Extra ID is recycled — as a new row, so requests stamped with the deleted one keep their label.
    //
    //Future<ExtraId> createExtraIdMeExtraIdsPost(ExtraIdCreate extraIdCreate) async
    test('test createExtraIdMeExtraIdsPost', () async {
      // TODO
    });

    // Delete Extra Id
    //
    // Delete an Extra ID: it can no longer be used to contact the user.
    //
    //Future deleteExtraIdMeExtraIdsExtraIdDelete(int extraId) async
    test('test deleteExtraIdMeExtraIdsExtraIdDelete', () async {
      // TODO
    });

    // List Extra Ids
    //
    // The current user's Extra IDs, by number.
    //
    //Future<BuiltList<ExtraId>> listExtraIdsMeExtraIdsGet() async
    test('test listExtraIdsMeExtraIdsGet', () async {
      // TODO
    });

    // Update Extra Id
    //
    // Edit the label, note or picture. Fields left out of the body stay as they are.
    //
    //Future<ExtraId> updateExtraIdMeExtraIdsExtraIdPatch(int extraId, ExtraIdUpdate extraIdUpdate) async
    test('test updateExtraIdMeExtraIdsExtraIdPatch', () async {
      // TODO
    });

  });
}
