import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/providers/settings/client_settings_provider.dart';
import 'package:fladder/screens/settings/settings_list_tile.dart';
import 'package:fladder/screens/settings/widgets/settings_label_divider.dart';
import 'package:fladder/screens/settings/widgets/settings_list_group.dart';
import 'package:fladder/util/localization_helper.dart';

List<Widget> buildClientSettingsDashboard(BuildContext context, WidgetRef ref) {
  final clientSettings = ref.watch(clientSettingsProvider);
  return settingsListGroup(context, SettingsLabelDivider(label: context.localized.library(1)), [
    SettingsListTile(
      label: Text(context.localized.clientSettingsShowAllCollectionsTitle),
      subLabel: Text(context.localized.clientSettingsShowAllCollectionsDesc),
      onTap: () => ref
          .read(clientSettingsProvider.notifier)
          .update((current) => current.copyWith(showAllCollectionTypes: !current.showAllCollectionTypes)),
      trailing: Switch(
        value: clientSettings.showAllCollectionTypes,
        onChanged: (value) => ref
            .read(clientSettingsProvider.notifier)
            .update((current) => current.copyWith(showAllCollectionTypes: value)),
      ),
    ),
  ]);
}
