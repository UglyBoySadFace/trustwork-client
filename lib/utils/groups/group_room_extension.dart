import 'package:matrix/matrix.dart';

import 'package:fluffychat/utils/groups/groups_service.dart';

extension GroupRoomExtension on Room {
  /// Whether this is a group chat rather than a 1:1 contact chat. The
  /// middleware names every group room (`m.room.name`) and never a contact
  /// room, so this holds even before [GroupsService] has loaded.
  bool get isGroupRoom =>
      name.isNotEmpty || GroupsService.instance.findByMatrixRoomId(id) != null;
}
