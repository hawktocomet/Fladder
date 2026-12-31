import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/models/syncing/sync_item.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/providers/user_provider.dart';

/// Metadata-only shows, missing files and active downloads are not playable
/// offline. Keep the existing sync database and file locations untouched.
Future<List<SyncedItem>> playableOfflineItems(
  List<SyncedItem> items, {
  required String userId,
  Set<String> activeIds = const {},
}) async {
  final playable = <String, SyncedItem>{};
  for (final item in items) {
    if (item.userId != userId ||
        item.markedForDelete ||
        item.itemModel == null ||
        !item.hasVideoFile ||
        item.path == null ||
        activeIds.contains(item.id)) {
      continue;
    }
    try {
      if (await item.videoFile.exists() && await item.videoFile.length() > 0) {
        playable[item.id] = item;
      }
    } on FileSystemException {
      // An unavailable or concurrently deleted file is not playable.
      continue;
    }
  }
  return playable.values.toList()
    ..sort((a, b) => (a.sortName ?? a.itemModel!.name)
        .toLowerCase()
        .compareTo((b.sortName ?? b.itemModel!.name).toLowerCase()));
}

final offlineLibraryProvider = StreamProvider.autoDispose<List<SyncedItem>>((ref) {
  final userId = ref.watch(userProvider.select((user) => user?.id));
  if (kIsWeb || userId == null) return Stream.value(const []);
  final activeIds = ref.watch(activeDownloadTasksProvider).map((task) => task.taskId).toSet();
  return ref.watch(syncProvider.notifier).watchAllSyncedItems().asyncMap(
        (items) => playableOfflineItems(items, userId: userId, activeIds: activeIds),
      );
});
