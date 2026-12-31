import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:fladder/util/download_storage.dart';

void main() {
  late Directory temp;
  late Directory internal;
  late Directory primary;
  late Directory card;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('fladder-storage-test');
    internal = await Directory(p.join(temp.path, 'internal')).create();
    primary = await Directory(p.join(temp.path, 'primary')).create();
    card = await Directory(p.join(temp.path, '1234-ABCD', 'Android', 'data', 'fladder', 'files'))
        .create(recursive: true);
  });

  tearDown(() async => temp.delete(recursive: true));

  test('show internal and available removable storage only, without duplicates', () async {
    final locations = await androidDownloadStorageLocations(
      internal,
      primaryExternalDirectory: () async => primary,
      externalDirectories: () async => [primary, card, card, Directory(p.join(temp.path, 'absent'))],
    );
    expect(locations.map((entry) => entry.path), [internal.path, card.path]);
    expect(locations.last.label, 'SD card (1234-ABCD)');
  });

  test('storage selection checks writability without leaving probe files', () async {
    await verifyDownloadStorage(card);
    expect(await card.list().isEmpty, isTrue);
    await card.delete(recursive: true);
    await expectLater(verifyDownloadStorage(card), throwsA(isA<FileSystemException>()));
    expect(await card.exists(), isFalse);
  });

  test('new downloads use the chosen root; existing media remains unchanged', () async {
    final oldRoot = await Directory(p.join(internal.path, 'Synced', 'user')).create(recursive: true);
    final newRoot = await Directory(p.join(card.path, 'Synced', 'user')).create(recursive: true);
    final oldShow = await Directory(p.join(oldRoot.path, 'show')).create();
    final oldEpisode = await File(p.join(oldShow.path, 'episode.mkv')).writeAsString('old media');

    final newEpisode = downloadItemDirectory(root: newRoot, id: 'episode-2', parent: oldShow);
    expect(newEpisode.path, p.join(newRoot.path, 'episode-2'));
    await newEpisode.create();
    expect(await oldEpisode.readAsString(), 'old media');

    final newShow = Directory(p.join(newRoot.path, 'show'));
    expect(downloadItemDirectory(root: newRoot, id: 'episode-3', parent: newShow).path,
        p.join(newShow.path, 'episode-3'));
    expect(() => downloadItemDirectory(root: newRoot, id: '../bad'), throwsArgumentError);
  });
}
