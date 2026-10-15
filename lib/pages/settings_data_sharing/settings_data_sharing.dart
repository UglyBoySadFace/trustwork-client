import 'package:flutter/material.dart';

import 'package:fluffychat/pages/settings_data_sharing/settings_data_sharing_view.dart';
import 'package:fluffychat/pages/settings_data_sharing/view_model/settings_data_sharing_view_model.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

class SettingsDataSharing extends StatelessWidget {
  /// Edits this contact's individual levels instead of the global defaults.
  final String? contactId;

  const SettingsDataSharing({this.contactId, super.key});

  @override
  Widget build(BuildContext context) {
    final contactId = this.contactId;
    return ViewModelBuilder<SettingsDataSharingViewModel>(
      create: () => SettingsDataSharingViewModel(
        Matrix.of(context).store,
        contactId: contactId,
      ),
      builder: (context, viewModel, _) => SettingsDataSharingView(
        viewModel,
        contactName: contactId == null
            ? null
            : Matrix.of(context).contactsCache.label(contactId),
      ),
    );
  }
}
