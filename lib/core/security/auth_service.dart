import 'package:gatewan/core/data/app_database.dart';
import 'package:gatewan/core/security/secret_store.dart';
import 'package:local_auth/local_auth.dart';

enum AuthError { notRegistered, credentialsMissing, cancelled, failed }

class AuthException implements Exception {
  const AuthException(this.error);
  final AuthError error;
  @override
  String toString() => 'AuthException($error)';
}

/// Device lock abstraction (biometric or device credential).
abstract interface class DeviceLock {
  Future<bool> isAvailable();

  Future<bool> authenticate(String reason);
}

/// Uses the platform biometric / device credential prompt.
class LocalAuthDeviceLock implements DeviceLock {
  LocalAuthDeviceLock({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) {
    return _auth.authenticate(
      localizedReason: reason,
      biometricOnly: false,
      sensitiveTransaction: true,
      persistAcrossBackgrounding: false,
    );
  }
}

/// Login state. Login credentials live only in the secure store; they are
/// never cached in the database or in files.
class AuthService {
  AuthService({
    required this.db,
    required this.secretStore,
    required this.deviceLock,
  });

  static const registeredKey = 'auth.registered.v1';
  static const loginSecretKey = 'auth.login_secret.v1';

  final AppDatabase db;
  final SecretStore secretStore;
  final DeviceLock deviceLock;

  bool _signedIn = false;

  bool get isRegistered => db.readMeta(registeredKey) == '1';
  bool get signedIn => _signedIn;

  /// Creates the account secrets. The registration form will call this in
  /// the next step; step 2 only stores and checks the secure credential.
  Future<void> createAccount({required String loginSecret}) async {
    if (loginSecret.isEmpty) {
      throw const AuthException(AuthError.failed);
    }
    await secretStore.write(loginSecretKey, loginSecret);
    db.writeMeta(registeredKey, '1');
  }

  /// Signs in after checking the secure credential and the device lock.
  Future<void> signIn({required String reason}) async {
    if (!isRegistered) {
      throw const AuthException(AuthError.notRegistered);
    }
    final secret = await secretStore.read(loginSecretKey);
    if (secret == null || secret.isEmpty) {
      throw const AuthException(AuthError.credentialsMissing);
    }
    var available = false;
    try {
      available = await deviceLock.isAvailable();
    } catch (_) {
      available = false;
    }
    if (available) {
      bool ok;
      try {
        ok = await deviceLock.authenticate(reason);
      } catch (_) {
        throw const AuthException(AuthError.failed);
      }
      if (!ok) {
        throw const AuthException(AuthError.cancelled);
      }
    }
    _signedIn = true;
  }

  void signOut() {
    _signedIn = false;
  }
}
