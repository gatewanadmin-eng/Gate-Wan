import 'package:sqlite3/sqlite3.dart';

/// Local encrypted database backed by SQLCipher.
class AppDatabase {
  AppDatabase._(this._database, this._path, this.cipherVersion);

  static const int currentSchemaVersion = 2;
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
    2: [
      '''
      CREATE TABLE translation_cache (
        source_lang TEXT NOT NULL,
        target_lang TEXT NOT NULL,
        source_text TEXT NOT NULL,
        translated_text TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (source_lang, target_lang, source_text)
      )
      ''',
      '''
      CREATE TABLE model_installs (
        model_id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        country_code TEXT,
        installed_at TEXT NOT NULL,
        result_json TEXT NOT NULL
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

  void deleteMeta(String key) {
    _database.execute('DELETE FROM app_meta WHERE key = ?', [key]);
  }

  String? readCachedTranslation(
    String sourceLang,
    String targetLang,
    String sourceText,
  ) {
    final rows = _database.select(
      '''
      SELECT translated_text FROM translation_cache
      WHERE source_lang = ? AND target_lang = ? AND source_text = ?
      ''',
      [sourceLang, targetLang, sourceText],
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['translated_text'] as String;
  }

  void writeCachedTranslation({
    required String sourceLang,
    required String targetLang,
    required String sourceText,
    required String translatedText,
  }) {
    _database.execute(
      '''
      INSERT INTO translation_cache
        (source_lang, target_lang, source_text, translated_text, created_at)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(source_lang, target_lang, source_text)
      DO UPDATE SET translated_text = excluded.translated_text,
                    created_at = excluded.created_at
      ''',
      [
        sourceLang,
        targetLang,
        sourceText,
        translatedText,
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
  }

  void saveModelInstall({
    required String modelId,
    required String kind,
    required String? countryCode,
    required String resultJson,
  }) {
    _database.execute(
      '''
      INSERT INTO model_installs
        (model_id, kind, country_code, installed_at, result_json)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(model_id) DO UPDATE SET
        kind = excluded.kind,
        country_code = excluded.country_code,
        installed_at = excluded.installed_at,
        result_json = excluded.result_json
      ''',
      [
        modelId,
        kind,
        countryCode,
        DateTime.now().toUtc().toIso8601String(),
        resultJson,
      ],
    );
  }

  String? readModelInstall(String modelId) {
    final rows = _database.select(
      'SELECT result_json FROM model_installs WHERE model_id = ?',
      [modelId],
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['result_json'] as String;
  }

  void deleteModelInstall(String modelId) {
    _database.execute('DELETE FROM model_installs WHERE model_id = ?', [
      modelId,
    ]);
  }

  void close() {
    _database.close();
  }
}
