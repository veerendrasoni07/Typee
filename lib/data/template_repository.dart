import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:typemotion/data/local_database.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/template_item.dart';
import 'package:uuid/uuid.dart';

class UserTemplateRecord {
  final String id;
  final String name;
  final TemplateCategory category;
  final DateTime createdAt;
  final Project projectSnapshot;

  const UserTemplateRecord({
    required this.id,
    required this.name,
    required this.category,
    required this.createdAt,
    required this.projectSnapshot,
  });
}

class TemplateRepository {
  final LocalDatabase _dbProvider;
  static const _uuid = Uuid();

  TemplateRepository({LocalDatabase? dbProvider})
      : _dbProvider = dbProvider ?? LocalDatabase.instance;

  Future<List<UserTemplateRecord>> loadUserTemplates() async {
    final db = await _dbProvider.database;
    final rows = await db.query('user_templates', orderBy: 'created_at DESC');
    final result = <UserTemplateRecord>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row['payload_json'] as String);
        final proj = Project.fromJson(Map<String, dynamic>.from(decoded as Map));
        final catName = row['category'] as String?;
        final cat = TemplateCategory.values.firstWhere(
          (c) => c.name == catName,
          orElse: () => TemplateCategory.minimal,
        );
        result.add(
          UserTemplateRecord(
            id: row['id'] as String,
            name: row['name'] as String,
            category: cat,
            createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
                DateTime.now(),
            projectSnapshot: proj,
          ),
        );
      } catch (_) {}
    }
    return result;
  }

  Future<UserTemplateRecord> saveAsTemplate({
    required Project project,
    required String name,
    required TemplateCategory category,
  }) async {
    final db = await _dbProvider.database;
    final id = 'utpl_${_uuid.v4().substring(0, 8)}';
    final now = DateTime.now();
    final snapshot = project.copyWith(id: id, name: name.trim());
    await db.insert(
      'user_templates',
      {
        'id': id,
        'name': snapshot.name,
        'category': category.name,
        'created_at': now.toIso8601String(),
        'payload_json': jsonEncode(snapshot.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return UserTemplateRecord(
      id: id,
      name: snapshot.name,
      category: category,
      createdAt: now,
      projectSnapshot: snapshot,
    );
  }

  Future<void> deleteUserTemplate(String id) async {
    final db = await _dbProvider.database;
    await db.delete('user_templates', where: 'id = ?', whereArgs: [id]);
  }
}
