import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/auth/models/user_session.dart';

class LocalDatabaseService {
  static const _databaseName = 'socketflu_app.db';
  static const _databaseVersion = 1;
  static const _sessionTable = 'session';

  Database? _database;

  Future<void> init() async {
    _database ??= await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_sessionTable (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            user_id INTEGER NOT NULL,
            username TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<Database> get _db async {
    _database ??= await _openDatabase();
    return _database!;
  }

  Future<void> saveSession(UserSession session) async {
    final db = await _db;
    await db.insert(
      _sessionTable,
      {
        'id': 1,
        'user_id': session.userId,
        'username': session.username,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserSession?> getSession() async {
    final db = await _db;
    final rows = await db.query(
      _sessionTable,
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    return UserSession(
      userId: row['user_id'] as int,
      username: row['username'] as String,
    );
  }

  Future<void> clearSession() async {
    final db = await _db;
    await db.delete(_sessionTable, where: 'id = ?', whereArgs: [1]);
  }
}
