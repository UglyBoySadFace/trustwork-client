import 'package:matrix/matrix.dart';

/// Blanks my Matrix display name if it is set.
///
/// The Matrix profile is readable by anyone who knows my Trustwork number and
/// is copied into every room I'm in, including the room of a contact request
/// I haven't accepted. My real name there would tell the requester who I am
/// before I decide. Names come from the middleware (`GET /contacts`, request
/// cards), which knows who may see them. Earlier versions of the app did
/// write the name there, hence the cleanup on every start.
Future<void> clearMatrixDisplayName(Client client) async {
  final userId = client.userID;
  if (userId == null) return;
  try {
    // Asked directly: the SDK's cached profile keeps the old name once the
    // server has none.
    final field = await client.getProfileField(userId, 'displayname');
    final name = field['displayname'];
    if (name is! String || name.isEmpty) return;
    await client.setProfileField(userId, 'displayname', {'displayname': ''});
  } on MatrixException catch (e) {
    // M_NOT_FOUND: no name there, as it should be.
    if (e.error != MatrixError.M_NOT_FOUND) {
      Logs().w('[TW] clearing the Matrix display name failed: $e');
    }
  } catch (e) {
    Logs().w('[TW] clearing the Matrix display name failed: $e');
  }
}
