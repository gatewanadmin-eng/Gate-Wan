import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/security/database_key_manager.dart';
import 'package:gatewan/core/security/secret_store.dart';

class _MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    values.clear();
  }
}

void main() {
  group('DatabaseKeyManager', () {
    test('creates a 256-bit key and returns the same key later', () async {
      final store = _MemorySecretStore();
      final manager = DatabaseKeyManager(store: store);

      final first = await manager.loadOrCreateHexKey();

      expect(first, matches(RegExp(r'^[0-9a-f]{64}$')));
      final stored = store.values[DatabaseKeyManager.storageKey];
      expect(stored, isNotNull);
      expect(
        base64Decode(stored!),
        hasLength(DatabaseKeyManager.keyLengthBytes),
      );

      final second = await manager.loadOrCreateHexKey();
      expect(second, first);
    });

    test('creates different keys for different stores', () async {
      final first = await DatabaseKeyManager(store: _MemorySecretStore())
          .loadOrCreateHexKey();
      final second = await DatabaseKeyManager(store: _MemorySecretStore())
          .loadOrCreateHexKey();

      expect(first, isNot(equals(second)));
    });

    test('rejects a stored key with invalid base64', () async {
      final store = _MemorySecretStore()
        ..values[DatabaseKeyManager.storageKey] = '***';
      final manager = DatabaseKeyManager(store: store);

      await expectLater(
        manager.loadOrCreateHexKey(),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects a stored key with a wrong length', () async {
      final store = _MemorySecretStore()
        ..values[DatabaseKeyManager.storageKey] = base64Encode(
          List<int>.filled(16, 1),
        );
      final manager = DatabaseKeyManager(store: store);

      await expectLater(
        manager.loadOrCreateHexKey(),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
