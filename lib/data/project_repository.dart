import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/data/local_database.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:uuid/uuid.dart';

class ProjectRepository {
  final LocalDatabase _dbProvider;
  final AssetManager _assetManager;
  static const _uuid = Uuid();

  ProjectRepository({
    LocalDatabase? dbProvider,
    AssetManager? assetManager,
  })  : _dbProvider = dbProvider ?? LocalDatabase.instance,
        _assetManager = assetManager ?? AssetManager();

  Future<List<Project>> loadAllProjects() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'projects',
      orderBy: 'updated_at DESC',
    );
    final result = <Project>[];
    for (final row in rows) {
      try {
        final raw = row['payload_json'] as String;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          result.add(Project.fromJson(decoded));
        } else if (decoded is Map) {
          result.add(Project.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        final id = (row['id'] as String?) ?? _uuid.v4();
        final name = (row['name'] as String?) ?? 'Recovered Project';
        result.add(Project.fromJson({'id': id, 'name': name}));
      }
    }
    return result;
  }

  Future<Project?> getProjectById(String id) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      final raw = rows.first['payload_json'] as String;
      final decoded = jsonDecode(raw);
      return Project.fromJson(Map<String, dynamic>.from(decoded as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProject(Project project) async {
    final db = await _dbProvider.database;
    final payload = jsonEncode(project.toJson());
    await db.insert(
      'projects',
      {
        'id': project.id,
        'name': project.name,
        'schema_version': project.schemaVersion,
        'updated_at': project.updatedAt.toIso8601String(),
        'payload_json': payload,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Project> renameProject(Project project, String newName) async {
    final trimmed = newName.trim();
    final safeName = trimmed.isEmpty ? project.name : trimmed;
    final updated = project.copyWith(
      name: safeName,
      updatedAt: DateTime.now(),
    );
    await saveProject(updated);
    return updated;
  }

  Future<Project> duplicateProject(Project source) async {
    final newId = _uuid.v4();
    final now = DateTime.now();

    final existing = await loadAllProjects();
    final existingNames = existing.map((e) => e.name.toLowerCase()).toSet();
    String candidate = '${source.name} Copy';
    int counter = 2;
    while (existingNames.contains(candidate.toLowerCase())) {
      candidate = '${source.name} Copy $counter';
      counter++;
    }

    final copiedBgImg = await _assetManager.duplicateAssetFile(
      newId,
      source.background.imagePath,
    );

    final copiedNodes = <CompositionLayer>[];
    for (final node in source.nodes) {
      var nextNode = node;
      if (node.imageData?.imagePath != null) {
        final copied = await _assetManager.duplicateAssetFile(
          newId,
          node.imageData!.imagePath,
        );
        if (copied != null) {
          nextNode = nextNode.copyWith(
            imageData: node.imageData!.copyWith(imagePath: copied),
          );
        }
      }
      if (node.svgData?.assetPath != null) {
        final copied = await _assetManager.duplicateAssetFile(
          newId,
          node.svgData!.assetPath,
        );
        if (copied != null) {
          nextNode = nextNode.copyWith(
            svgData: node.svgData!.copyWith(assetPath: copied),
          );
        }
      }
      copiedNodes.add(nextNode);
    }

    final copy = source.copyWith(
      id: newId,
      name: candidate,
      createdAt: now,
      updatedAt: now,
      nodes: copiedNodes,
      background: copiedBgImg != null
          ? source.background.copyWith(imagePath: copiedBgImg)
          : source.background,
    );
    await saveProject(copy);
    return copy;
  }

  Future<void> deleteProject(String projectId) async {
    final db = await _dbProvider.database;
    await db.delete('projects', where: 'id = ?', whereArgs: [projectId]);
    await _assetManager.deleteProjectAssets(projectId);
  }
}
