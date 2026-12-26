import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:uuid/uuid.dart';

class LocalAssetEntry {
  final String path;
  final String fileName;
  final String projectId;
  final bool isSvg;
  final int sizeBytes;
  final DateTime modifiedAt;

  const LocalAssetEntry({
    required this.path,
    required this.fileName,
    required this.projectId,
    required this.isSvg,
    required this.sizeBytes,
    required this.modifiedAt,
  });
}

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
    String sourceFilePath, {
    String prefix = 'img',
  }) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected image file no longer exists.');
    }
    final dir = await getProjectAssetsDir(projectId);
    final ext = p.extension(sourceFilePath).toLowerCase();
    final safeExt = ext.isNotEmpty ? ext : '.png';
    final fileName = '${prefix}_${_uuid.v4().substring(0, 8)}$safeExt';
    final destPath = p.join(dir.path, fileName);
    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Validates and imports a local SVG file into project storage.
  Future<({String path, String sanitizedSvg})> importSvgForProject(
    String projectId,
    String sourceFilePath,
  ) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected SVG file no longer exists.');
    }
    final raw = await sourceFile.readAsString();
    final validation = SvgValidator.validateAndSanitize(raw);
    if (!validation.valid || validation.sanitizedSvg == null) {
      throw FormatException(validation.error ?? 'Invalid SVG file.');
    }
    final dir = await getProjectAssetsDir(projectId);
    final fileName = 'svg_${_uuid.v4().substring(0, 8)}.svg';
    final destPath = p.join(dir.path, fileName);
    await File(destPath).writeAsString(validation.sanitizedSvg!, flush: true);
    return (path: destPath, sanitizedSvg: validation.sanitizedSvg!);
  }

  /// Copies project assets when duplicating a project so deletion of one
  /// project never breaks the other.
  Future<String?> duplicateAssetFile(
    String targetProjectId,
    String? existingPath,
  ) async {
    if (existingPath == null || existingPath.isEmpty) return null;
    final file = File(existingPath);
    if (!await file.exists()) return null;
    return importImageForProject(targetProjectId, existingPath);
  }

  Future<String?> duplicateImageAsset(
    String targetProjectId,
    String? existingImagePath,
  ) =>
      duplicateAssetFile(targetProjectId, existingImagePath);

  Future<List<LocalAssetEntry>> listAllUserAssets() async {
    final docs = await _appDocsDir;
    final root = Directory(p.join(docs.path, 'typemotion_assets'));
    if (!await root.exists()) return const [];
    final entries = <LocalAssetEntry>[];
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        final stat = await entity.stat();
        final rel = p.relative(entity.path, from: root.path);
        final parts = p.split(rel);
        final projectId = parts.isNotEmpty ? parts.first : 'shared';
        final ext = p.extension(entity.path).toLowerCase();
        entries.add(
          LocalAssetEntry(
            path: entity.path,
            fileName: p.basename(entity.path),
            projectId: projectId,
            isSvg: ext == '.svg',
            sizeBytes: stat.size,
            modifiedAt: stat.modified,
          ),
        );
      }
    }
    entries.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return entries;
  }

  Future<void> deleteAssetFile(String path) async {
    final f = File(path);
    if (await f.exists()) {
      await f.delete();
    }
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
