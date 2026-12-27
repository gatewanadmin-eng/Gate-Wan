import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:gatewan/core/security/secret_store.dart';

/// Creates and reads the 256-bit SQLCipher key kept in the secure store.
class DatabaseKeyManager {
  DatabaseKeyManager({required this.store, Random? random})
    : _random = random ?? Random.secure();

  static const String storageKey = 'gatewan.local_db_key.v1';
  static const int keyLengthBytes = 32;
  static final RegExp _hexKeyPattern = RegExp(r'^[0-9a-f]{64}$');

  final SecretStore store;
  final Random _random;

  /// Returns a 64-character hexadecimal key for SQLCipher.
  ///
  /// A new key is generated once and written to the secure store. Later calls
  /// return the same key. Invalid stored values are rejected, never replaced.
  Future<String> loadOrCreateHexKey() async {
    final existing = await store.read(storageKey);
    if (existing != null) {
      return _decodeHexKey(existing);
    }

    final bytes = Uint8List(keyLengthBytes);
    try {
      for (var i = 0; i < keyLengthBytes; i++) {
        bytes[i] = _random.nextInt(256);
      }
      final hexKey = _toHex(bytes);
      await store.write(storageKey, base64Encode(bytes));
      return hexKey;
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  String _decodeHexKey(String encoded) {
    final Uint8List bytes;
    try {
      bytes = base64Decode(encoded);
    } on FormatException {
      throw const FormatException('Stored database key is not valid base64.');
    }

    try {
      if (bytes.length != keyLengthBytes) {
        throw const FormatException(
          'Stored database key has an invalid length.',
        );
      }
      final hexKey = _toHex(bytes);
      if (!_hexKeyPattern.hasMatch(hexKey)) {
        throw const FormatException('Stored database key is invalid.');
      }
      return hexKey;
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  static String _toHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
