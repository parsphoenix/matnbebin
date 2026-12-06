import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/entities/subtitle_models.dart';
import '../../domain/repositories/repositories.dart';

/// Optional local SQLite persistence for saved subtitle transcripts.
class TranscriptDatabase implements TranscriptRepository {
  TranscriptDatabase({Database? databaseOverride})
      : _db = databaseOverride;

  Database? _db;

  Future<Database> _database() async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'matnbebin_transcripts.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transcripts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id TEXT NOT NULL,
            original_text TEXT NOT NULL,
            translated_text TEXT NOT NULL,
            source_language TEXT NOT NULL,
            target_language TEXT NOT NULL,
            provider_name TEXT NOT NULL,
            created_at_ms INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_transcripts_created ON transcripts(created_at_ms DESC)',
        );
      },
    );
    return _db!;
  }

  @override
  Future<int> insert(TranscriptEntry entry) async {
    final db = await _database();
    return db.insert('transcripts', entry.toMap());
  }

  @override
  Future<List<TranscriptEntry>> query({
    String? searchQuery,
    int limit = 200,
  }) async {
    final db = await _database();
    final trimmed = searchQuery?.trim() ?? '';
    final List<Map<String, Object?>> rows;
    if (trimmed.isEmpty) {
      rows = await db.query(
        'transcripts',
        orderBy: 'created_at_ms DESC',
        limit: limit,
      );
    } else {
      final pattern = '%$trimmed%';
      rows = await db.query(
        'transcripts',
        where: 'original_text LIKE ? OR translated_text LIKE ?',
        whereArgs: [pattern, pattern],
        orderBy: 'created_at_ms DESC',
        limit: limit,
      );
    }
    return rows.map(TranscriptEntry.fromMap).toList();
  }

  @override
  Future<void> deleteById(int id) async {
    final db = await _database();
    await db.delete('transcripts', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearAll() async {
    final db = await _database();
    await db.delete('transcripts');
  }
}
