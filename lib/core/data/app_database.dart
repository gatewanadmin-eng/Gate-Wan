import 'package:sqlite3/sqlite3.dart';

/// Local encrypted database backed by SQLCipher.
class AppDatabase {
  AppDatabase._(this._database, this._path, this.cipherVersion);

  static const int currentSchemaVersion = 1;
  static final RegExp _hexKeyPattern = RegExp(r'^[0-9a-f]{64}$');

  static const Map<int, List<String>> _migrations = {
    1: [
      '''
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
      ''',
    ],
  };

  final Database _database;
  final String _path;
  final String cipherVersion;

  String get path => _path;

  /// Opens (or creates) an encrypted database and applies pending migrations.
  ///
  /// [hexKey] must be 64 lowercase hexadecimal characters (256 bits).
  static AppDatabase open({required String path, required String hexKey}) {
    if (!_hexKeyPattern.hasMatch(hexKey)) {
      throw ArgumentError.value(
        'invalid',
        'hexKey',
        'The database key must be 64 lowercase hexadecimal characters.',
      );
    }

    final database = sqlite3.open(path);
    try {
      database.execute('PRAGMA key = "x\'$hexKey\'"');

      final cipherRows = database.select('PRAGMA cipher_version');
      final cipher = cipherRows.isEmpty
          ? ''
          : cipherRows.first.values.first?.toString() ?? '';
      if (cipher.isEmpty) {
        throw StateError('SQLCipher is not available in this build.');
      }

      // Reading the schema makes SQLCipher validate the key on existing files.
      database.select('SELECT count(*) FROM sqlite_master');
      database.execute('PRAGMA foreign_keys = ON');
      _applyMigrations(database);

      return AppDatabase._(database, path, cipher);
    } catch (_) {
      database.close();
      rethrow;
    }
  }

  static void _applyMigrations(Database database) {
    database.execute('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version INTEGER PRIMARY KEY,
        applied_at TEXT NOT NULL
      )
    ''');

    final applied = database
        .select('SELECT version FROM schema_migrations')
        .map((row) => row['version'] as int)
        .toSet();

    for (final migration in _migrations.entries) {
      if (applied.contains(migration.key)) {
        continue;
      }
      database.execute('BEGIN IMMEDIATE');
      try {
        for (final statement in migration.value) {
          database.execute(statement);
        }
        database.execute(
          'INSERT INTO schema_migrations (version, applied_at) VALUES (?, ?)',
          [migration.key, DateTime.now().toUtc().toIso8601String()],
        );
        database.execute('COMMIT');
      } catch (_) {
        database.execute('ROLLBACK');
        rethrow;
      }
    }
  }

  int get schemaVersion {
    final rows = _database.select(
      'SELECT COALESCE(MAX(version), 0) AS version FROM schema_migrations',
    );
    return rows.first['version'] as int;
  }

  void writeMeta(String key, String value) {
    _database.execute(
      '''
      INSERT INTO app_meta (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
      ''',
      [key, value],
    );
  }

  String? readMeta(String key) {
    final rows = _database.select('SELECT value FROM app_meta WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String;
  }

  void close() {
    _database.close();
  }
}
