import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fladder/models/syncing/sync_item.dart';
import 'package:fladder/providers/offline_library_provider.dart';

import 'library_browse_test.dart' show movie;

void main() {
  late Directory storage;

  setUp(() async {
    storage = await Directory.systemTemp.createTemp('fladder-offline-test');
  });

  tearDown(() async {
    await storage.delete(recursive: true);
  });

  Future<SyncedItem> entry(
    String id, {
    String user = 'test-user',
    bool exists = true,
    bool empty = false,
    bool metadataOnly = false,
    bool deleted = false,
    String? parent,
  }) async {
    final file = File('${storage.path}/$id.mkv');
    if (exists && !metadataOnly) await file.writeAsBytes(empty ? [] : [1, 2, 3]);
    return SyncedItem(
      id: id,
      userId: user,
      path: storage.path,
      parentId: parent,
      videoFileName: metadataOnly ? null : '$id.mkv',
      fileSize: metadataOnly ? null : 3,
      itemModel: movie(id),
      markedForDelete: deleted,
    );
  }

  test('offline library only lists real, non-empty, completed downloads for the current account', () async {
    final items = [
      await entry('show', metadataOnly: true),
      await entry('episode', parent: 'show'),
      await entry('movie'),
      await entry('missing', exists: false),
      await entry('empty', empty: true),
      await entry('active'),
      await entry('deleted', deleted: true),
      await entry('other-user', user: 'other'),
    ];
    final result = await playableOfflineItems(items, userId: 'test-user', activeIds: {'active'});
    expect(result.map((item) => item.id), ['episode', 'movie']);
  });

  test('duplicate links do not duplicate titles and no downloads returns an empty list', () async {
    final item = await entry('movie');
    expect(await playableOfflineItems([item, item], userId: 'test-user'), hasLength(1));
    expect(await playableOfflineItems([], userId: 'test-user'), isEmpty);
  });
}
