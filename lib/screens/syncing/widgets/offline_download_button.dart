import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/series_model.dart';
import 'package:fladder/providers/sync/sync_provider_helpers.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/syncing/sync_button.dart';
import 'package:fladder/screens/syncing/sync_item_details.dart';
import 'package:fladder/util/localization_helper.dart';

/// Visible on the detail screen in both touch and controller modes.
class OfflineDownloadButton extends ConsumerWidget {
  final ItemBaseModel item;
  const OfflineDownloadButton({required this.item, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const SizedBox.shrink();
    final canDownload = ref.watch(userProvider.select((user) => user?.canDownload ?? false));
    final synced = ref.watch(syncedItemProvider(item));
    return synced.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (existing) {
        if (existing == null && (!canDownload || !item.syncAble || item.canDownload == false)) {
          return const SizedBox.shrink();
        }
        return FilledButton.tonalIcon(
          onPressed: () async {
            if (existing != null) {
              await showSyncItemDetails(context, existing, ref);
            } else {
              await ref.read(syncProvider.notifier).addSyncItem(context, item);
              if (item is SeriesModel && context.mounted) {
                final registered = await ref.read(syncProvider.notifier).getSyncedItem(item.id);
                if (registered != null && context.mounted) {
                  await showSyncItemDetails(context, registered, ref);
                }
              }
            }
          },
          icon: existing != null
              ? SyncButton(item: item, syncedItem: existing)
              : const Icon(IconsaxPlusLinear.arrow_down_2),
          label: Text(existing != null || item is SeriesModel
              ? context.localized.downloadsTitle
              : context.localized.downloadFile(item.type.label(context.localized).toLowerCase())),
        );
      },
    );
  }
}
