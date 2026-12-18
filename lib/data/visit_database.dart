import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

class VisitDatabase {
  static const _databaseName = 'field_visits.db';
  static const _tableName = 'visits';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      p.join(dbPath, _databaseName),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at TEXT NOT NULL,
            sync_status TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            next_retry_at TEXT,
            last_error TEXT
          )
        ''');
      },
    );
    return _database!;
  }

  Future<void> insertVisit(Visit visit) async {
    final db = await database;
    await db.insert(_tableName, visit.toMap());
  }

  Future<List<Visit>> getVisits() async {
    final db = await database;
    final rows = await db.query(_tableName, orderBy: 'created_at DESC');
    return rows.map(Visit.fromMap).toList();
  }

  Future<void> updateVisit(Visit visit) async {
    final db = await database;
    await db.update(
      _tableName,
      visit.toMap(),
      where: 'id = ?',
      whereArgs: [visit.id],
    );
  }
}
