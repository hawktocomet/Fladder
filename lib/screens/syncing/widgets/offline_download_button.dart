import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/season_model.dart';
import 'package:fladder/models/items/series_model.dart';
import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/sync/sync_provider_helpers.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/shared/fladder_notification_overlay.dart';
import 'package:fladder/screens/syncing/sync_item_details.dart';
import 'package:fladder/util/localization_helper.dart';

bool offersOfflineDownload(ItemBaseModel item) =>
    item.syncAble || item is SeasonModel || item is SeriesModel;

/// Keep this entry point visible even during permission/database loading.
/// Jellyfin's actual permissions remain authoritative.
Future<void> openOfflineDownload(BuildContext context, WidgetRef ref, ItemBaseModel item) async {
  try {
    final sync = ref.read(syncProvider.notifier);
    final existing = await sync.getSyncedItem(item.id);
    if (!context.mounted) return;
    final active = ref.read(activeDownloadTasksProvider).any((task) => task.taskId == item.id);
    final container = item is SeriesModel || item is SeasonModel || !item.playAble;
    if (existing != null && (existing.videoFile.existsSync() || active || container)) {
      await showSyncItemDetails(context, existing, ref);
      return;
    }

    if (ref.read(offlineStateProvider)) {
      FladderSnack.show(context.localized.offlineDownloadConnect, context: context);
      return;
    }
    var allowed = ref.read(userProvider)?.policy?.enableContentDownloading;
    if (allowed == null) {
      allowed = await ref.read(userProvider.notifier).refreshLibraryAccount();
      if (!context.mounted) return;
    }
    if (allowed != true) {
      FladderSnack.show(
        allowed == false
            ? context.localized.offlineDownloadAccountDenied
            : context.localized.offlineDownloadVerifyFailed,
        context: context,
      );
      return;
    }
    // Series/season folders are just metadata containers. The server still
    // controls access to each actual media file. Never ignore a leaf denial.
    if (item.canDownload == false && item is! SeriesModel && item is! SeasonModel) {
      FladderSnack.show(context.localized.offlineDownloadItemDenied, context: context);
      return;
    }

    if (existing != null) {
      await sync.syncSyncedItem(context, existing);
    } else {
      await sync.addSyncItem(context, item);
      if (item is SeriesModel && context.mounted) {
        final registered = await sync.getSyncedItem(item.id);
        if (registered != null && context.mounted) {
          await showSyncItemDetails(context, registered, ref);
        }
      }
    }
  } catch (_) {
    if (context.mounted) {
      FladderSnack.show(context.localized.unableToSyncItem(item.name), context: context);
    }
  }
}

class OfflineDownloadButton extends ConsumerStatefulWidget {
  final ItemBaseModel item;
  const OfflineDownloadButton({required this.item, super.key});

  @override
  ConsumerState<OfflineDownloadButton> createState() => _OfflineDownloadButtonState();
}

class _OfflineDownloadButtonState extends ConsumerState<OfflineDownloadButton> {
  bool working = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    if (kIsWeb || !offersOfflineDownload(item)) return const SizedBox.shrink();
    final existing = ref.watch(syncedItemProvider(item)).value;
    final downloading = ref.watch(activeDownloadTasksProvider).any((task) => task.taskId == item.id);
    final managing = existing != null && (existing.videoFile.existsSync() || downloading);
    return FilledButton.tonalIcon(
      onPressed: working
          ? null
          : () async {
              setState(() => working = true);
              try {
                await openOfflineDownload(context, ref, item);
              } finally {
                if (mounted) setState(() => working = false);
              }
            },
      icon: working
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(managing ? IconsaxPlusLinear.cloud : IconsaxPlusLinear.arrow_down_2),
      label: Text(managing
          ? context.localized.downloadsTitle
          : context.localized.downloadFile(item.type.label(context.localized).toLowerCase())),
    );
  }
}
