import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/screens/settings/settings_list_tile.dart';
import 'package:fladder/screens/shared/input_fields.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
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
            if (!kIsWeb)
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
          ],
        ),
      ),
    );
  }
}
