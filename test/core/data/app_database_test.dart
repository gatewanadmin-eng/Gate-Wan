import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/data/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const hexKey =
      '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
  const wrongKey =
      '1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100';

  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('gatewan_db_test_');
  });

  tearDown(() async {
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  });

  String dbPath() => '${directory.path}/gatewan.db';

  test('creates an encrypted SQLCipher database and persists data', () {
    final path = dbPath();
    final database = AppDatabase.open(path: path, hexKey: hexKey);
    try {
      expect(database.cipherVersion, isNotEmpty);
      expect(database.schemaVersion, AppDatabase.currentSchemaVersion);
      database.writeMeta('probe', 'top-secret-value');
    } finally {
      database.close();
    }

    final bytes = File(path).readAsBytesSync();
    expect(latin1.decode(bytes).contains('top-secret-value'), isFalse);
    expect(
      bytes.take(16).toList(),
      isNot(equals(utf8.encode('SQLite format 3\u0000'))),
    );

    final reopened = AppDatabase.open(path: path, hexKey: hexKey);
    try {
      expect(reopened.readMeta('probe'), 'top-secret-value');
      expect(reopened.schemaVersion, AppDatabase.currentSchemaVersion);
    } finally {
      reopened.close();
    }
  });

  test('rejects a wrong key for an existing database', () {
    final path = dbPath();
    final database = AppDatabase.open(path: path, hexKey: hexKey);
    database.close();

    expect(
      () => AppDatabase.open(path: path, hexKey: wrongKey),
      throwsA(isA<SqliteException>()),
    );
  });

  test('plain SQLite cannot read the encrypted file', () {
    final path = dbPath();
    final database = AppDatabase.open(path: path, hexKey: hexKey);
    database.writeMeta('probe', 'hidden');
    database.close();

    final plain = sqlite3.open(path);
    try {
      expect(
        () => plain.select('SELECT count(*) FROM sqlite_master'),
        throwsA(isA<SqliteException>()),
      );
    } finally {
      plain.close();
    }
  });

  test('rejects a key that is not 64 lowercase hex characters', () {
    expect(
      () => AppDatabase.open(path: dbPath(), hexKey: 'abc'),
      throwsArgumentError,
    );
  });
}
