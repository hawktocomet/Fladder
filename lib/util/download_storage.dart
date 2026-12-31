import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Android's app-private external directories are writable by both Dart and
/// the background downloader. A Storage Access Framework URI is not a normal
/// filesystem path and must not be passed to the existing download engine.
class DownloadStorageLocation {
  const DownloadStorageLocation({required this.path, required this.label});

  final String path;
  final String label;
}

Future<List<DownloadStorageLocation>> androidDownloadStorageLocations(
  Directory internalDirectory, {
  Future<Directory?> Function()? primaryExternalDirectory,
  Future<List<Directory>?> Function()? externalDirectories,
}) async {
  final result = [
    DownloadStorageLocation(path: internalDirectory.path, label: 'Internal storage'),
  ];
  final primary = await (primaryExternalDirectory ?? getExternalStorageDirectory)();
  final external = await (externalDirectories ?? getExternalStorageDirectories)();
  final seen = {
    p.normalize(internalDirectory.path),
    if (primary != null) p.normalize(primary.path),
  };
  for (final directory in external ?? <Directory>[]) {
    if (!seen.add(p.normalize(directory.path)) || !await directory.exists()) continue;
    String? volume;
    for (final part in p.split(directory.path)) {
      if (RegExp(r'^[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}$').hasMatch(part)) {
        volume = part;
        break;
      }
    }
    result.add(DownloadStorageLocation(
      path: directory.path,
      label: volume == null ? 'External storage' : 'SD card ($volume)',
    ));
  }
  return result;
}

/// Verify the root is mounted and genuinely writable before storing a choice.
/// Never create an unavailable removable volume's root or silently fall back.
Future<void> verifyDownloadStorage(Directory directory) async {
  if (!p.isAbsolute(directory.path) || !await directory.exists()) {
    throw FileSystemException('Download storage is unavailable', directory.path);
  }
  final probe = await directory.createTemp('.fladder-storage-check-');
  try {
    await File(p.join(probe.path, 'write-test')).writeAsString('Fladder Lite', flush: true);
  } finally {
    await probe.delete(recursive: true);
  }
}

/// The DB links containers and children by ID, independently of their paths.
/// A newly downloaded child of an existing show/album on a different volume
/// must use the new storage root, not the old parent's directory.
Directory downloadItemDirectory({
  required Directory root,
  required String id,
  Directory? parent,
}) {
  final rootPath = p.normalize(root.path);
  final parentPath = parent == null ? null : p.normalize(parent.path);
  final base = parentPath != null &&
          (rootPath == parentPath || p.isWithin(rootPath, parentPath))
      ? parentPath
      : rootPath;
  if (id.isEmpty || p.basename(id) != id || id == '.' || id == '..') {
    throw ArgumentError.value(id, 'id', 'Invalid download item ID');
  }
  return Directory(p.join(base, id));
}
