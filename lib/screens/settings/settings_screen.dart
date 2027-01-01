import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/settings/client_settings_provider.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/screens/settings/settings_list_tile.dart';
import 'package:fladder/screens/shared/input_fields.dart';
import 'package:fladder/screens/shared/media/external_urls.dart';
import 'package:fladder/util/application_info.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/download_storage.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/router_extension.dart';

/// The only visible settings page. Keep account and storage details; playback,
/// appearance, administration and other upstream configuration pages are hidden.
@RoutePage()
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    final app = ref.watch(applicationInfoProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.localized.settings),
        leading: BackButton(onPressed: () => context.router.popBack()),
      ),
      body: SafeArea(
        child: ListView(
          padding: AdaptiveLayout.adaptivePadding(context),
          children: [
            SettingsListTile(
              label: Text(context.localized.server),
              subLabel: Text(user?.credentials.url ?? ''),
              icon: IconsaxPlusLinear.cloud,
              autoFocus: true,
              onTap: () => openSimpleTextInput(
                context,
                user?.credentials.url,
                (value) async {
                  final success = await ref.read(userProvider.notifier).setServerURL(value);
                  if (!context.mounted) return;
                  if (success) {
                    await ref.read(connectivityStatusProvider.notifier).checkConnectivity(immediate: true);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.localized.unableToConnectHost)),
                    );
                  }
                },
                context.localized.server,
                context.localized.settingsServerUrlSetDesc,
              ),
            ),
            SettingsListTile(
              label: Text(context.localized.settingsLocalUrlTitle),
              subLabel: Text(user?.credentials.localUrl ?? context.localized.none),
              icon: IconsaxPlusLinear.global,
              onTap: () => openSimpleTextInput(
                context,
                user?.credentials.localUrl,
                (value) => ref.read(userProvider.notifier).setLocalURL(value),
                context.localized.settingsLocalUrlSetTitle,
                context.localized.settingsLocalUrlSetDesc,
              ),
            ),
            if (!kIsWeb && Platform.isAndroid)
              const _DownloadStorageTile()
            else if (!kIsWeb)
              SettingsListTile(
                label: Text(context.localized.downloadsPath),
                subLabel: Text(ref.watch(syncProvider.notifier).savePath ?? context.localized.none),
                icon: IconsaxPlusLinear.folder_2,
              ),
            SettingsListTile(
              label: Text(context.localized.switchUser),
              subLabel: Text(user?.name ?? ''),
              icon: IconsaxPlusLinear.arrow_swap_horizontal,
              onTap: () async {
                await ref.read(userProvider.notifier).logoutUser();
                if (context.mounted) context.router.root.replaceAll([LoginRoute()]);
              },
            ),
            SettingsListTile(
              label: const Text('Fladder-Lite releases'),
              subLabel: Text('${app.version} • Build ${app.buildNumber}'),
              icon: IconsaxPlusLinear.global,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => launchUrl(context, 'https://github.com/hawktocomet/Fladder/releases'),
            ),
          ],
        ),
      ),
    );
  }
}


/// One storage picker, without reinstating the upstream settings categories.
class _DownloadStorageTile extends ConsumerWidget {
  const _DownloadStorageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(clientSettingsProvider.select((settings) => settings.syncPath));
    final sync = ref.watch(syncProvider.notifier);
    final internal = sync.mobileDirectory;
    final external = selected != null && selected != internal.path;
    return SettingsListTile(
      label: const Text('Download storage'),
      subLabel: Text(external
          ? 'External storage${Directory(selected ?? internal.path).existsSync() ? "" : " (unavailable)"}'
          : 'Internal storage'),
      icon: IconsaxPlusLinear.folder_2,
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        List<DownloadStorageLocation> locations;
        try {
          locations = await androidDownloadStorageLocations(internal);
        } catch (_) {
          locations = [DownloadStorageLocation(path: internal.path, label: 'Internal storage')];
        }
        if (!context.mounted) return;
        final current = selected ?? internal.path;
        final choice = await showDialog<DownloadStorageLocation>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: const Text('Download storage'),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Text('New downloads use this location. Existing downloads stay where they are.'),
              ),
              for (final location in locations)
                ListTile(
                  autofocus: location.path == current ||
                      (!locations.any((entry) => entry.path == current) && location.path == internal.path),
                  leading: Icon(location.path == current ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                  title: Text(location.label),
                  subtitle: location.path == internal.path ? null : Text(location.path),
                  onTap: () => Navigator.of(dialogContext).pop(location),
                ),
              if (locations.length == 1)
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: Text('No removable storage is available. Insert a microSD card to use it.'),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
        if (choice == null || !context.mounted) return;
        try {
          // The card may have been removed while the dialog was open.
          await verifyDownloadStorage(Directory(choice.path));
          if (!context.mounted) return;
          await ref.read(clientSettingsProvider.notifier).setSyncPath(
                choice.path == internal.path ? null : choice.path,
              );
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Storage unavailable or not writable. No location was changed.')),
            );
          }
        }
      },
    );
  }
}
