import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Local mobile data store. Access tokens never enter SQLite; they stay in
/// flutter_secure_storage backed by Android Keystore/iOS Keychain.
class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();
  Database? _database;

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;
    final directory = await getDatabasesPath();
    final opened = await openDatabase(
      path.join(directory, 'c2ehrms_mobile.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pending_check_ins (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            accuracy_meters REAL,
            captured_at TEXT NOT NULL,
            queued_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE api_cache (
            cache_key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            saved_at TEXT NOT NULL
          )
        ''');
      },
    );
    _database = opened;
    return opened;
  }

  Future<int> enqueueCheckIn({
    required String employeeId,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required DateTime capturedAt,
  }) async {
    final db = await database;
    return db.insert('pending_check_ins', {
      'employee_id': employeeId,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy_meters': accuracyMeters,
      'captured_at': capturedAt.toUtc().toIso8601String(),
      'queued_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> pendingCheckInsFor(
      String employeeId) async {
    final db = await database;
    return db.query(
      'pending_check_ins',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
      orderBy: 'queued_at ASC',
    );
  }

  Future<void> deletePendingCheckIn(int id) async {
    final db = await database;
    await db.delete('pending_check_ins', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> cacheJson(String key, String payload) async {
    final db = await database;
    await db.insert(
      'api_cache',
      {
        'cache_key': key,
        'payload': payload,
        'saved_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> readCachedJson(String key) async {
    final db = await database;
    final rows = await db.query('api_cache',
        where: 'cache_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['payload'] as String?;
  }
}
