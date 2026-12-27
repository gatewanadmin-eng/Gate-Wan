import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores small secrets outside the app database.
abstract interface class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  Future<void> deleteAll();
}

/// Uses Android Keystore, Apple Keychain and the platform secure stores.
class FlutterSecureSecretStore implements SecretStore {
  const FlutterSecureSecretStore({this.storage = const FlutterSecureStorage()});

  final FlutterSecureStorage storage;

  @override
  Future<String?> read(String key) => storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => storage.delete(key: key);

  @override
  Future<void> deleteAll() => storage.deleteAll();
}
