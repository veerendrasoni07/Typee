import 'package:sqflite/sqflite.dart';
import 'package:typemotion/data/local_database.dart';
import 'package:typemotion/domain/models/export_record.dart';

class ExportRepository {
  final LocalDatabase _dbProvider;

  ExportRepository({LocalDatabase? dbProvider})
      : _dbProvider = dbProvider ?? LocalDatabase.instance;

  Future<List<ExportRecord>> loadHistory() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'export_history',
      orderBy: 'created_at DESC',
    );
    return rows.map(ExportRecord.fromMap).toList();
  }

  Future<void> addRecord(ExportRecord record) async {
    final db = await _dbProvider.database;
    await db.insert(
      'export_history',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecord(String id) async {
    final db = await _dbProvider.database;
    await db.delete('export_history', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    final db = await _dbProvider.database;
    await db.delete('export_history');
  }
}
