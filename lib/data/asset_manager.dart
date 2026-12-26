import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class AssetManager {
  static const _uuid = Uuid();

  Future<Directory> get _appDocsDir => getApplicationDocumentsDirectory();

  Future<Directory> getProjectAssetsDir(String projectId) async {
    final docs = await _appDocsDir;
    final dir = Directory(p.join(docs.path, 'typemotion_assets', projectId));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getExportsDir() async {
    final docs = await _appDocsDir;
    final dir = Directory(p.join(docs.path, 'typemotion_exports'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getTempDir() async {
    final temp = await getTemporaryDirectory();
    final dir = Directory(p.join(temp.path, 'typemotion_scratch'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies an imported gallery image into the project's private local storage.
  Future<String> importImageForProject(
    String projectId,
    String sourceFilePath,
  ) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected image file no longer exists.');
    }
    final dir = await getProjectAssetsDir(projectId);
    final ext = p.extension(sourceFilePath).toLowerCase();
    final safeExt = ext.isNotEmpty ? ext : '.jpg';
    final fileName = 'bg_${_uuid.v4().substring(0, 8)}$safeExt';
    final destPath = p.join(dir.path, fileName);
    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Copies project assets when duplicating a project so deletion of one
  /// project never breaks the other.
  Future<String?> duplicateImageAsset(
    String targetProjectId,
    String? existingImagePath,
  ) async {
    if (existingImagePath == null || existingImagePath.isEmpty) return null;
    final file = File(existingImagePath);
    if (!await file.exists()) return null;
    return importImageForProject(targetProjectId, existingImagePath);
  }

  Future<void> deleteProjectAssets(String projectId) async {
    final docs = await _appDocsDir;
    final dir = Directory(p.join(docs.path, 'typemotion_assets', projectId));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Future<bool> assetExists(String? path) async {
    if (path == null || path.isEmpty) return false;
    return File(path).exists();
  }

  Future<int> clearTemporaryFiles() async {
    int freedBytes = 0;
    final scratch = await getTempDir();
    if (await scratch.exists()) {
      await for (final entity in scratch.list(recursive: true)) {
        if (entity is File) {
          freedBytes += await entity.length();
          await entity.delete();
        }
      }
    }
    return freedBytes;
  }

  Future<({int assetsBytes, int exportsBytes, int tempBytes})>
      calculateStorageUsage() async {
    final docs = await _appDocsDir;
    final assetsDir = Directory(p.join(docs.path, 'typemotion_assets'));
    final exportsDir = Directory(p.join(docs.path, 'typemotion_exports'));
    final tempDir = await getTempDir();

    return (
      assetsBytes: await _dirSize(assetsDir),
      exportsBytes: await _dirSize(exportsDir),
      tempBytes: await _dirSize(tempDir),
    );
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }
}
