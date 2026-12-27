import 'dart:io';

import 'package:gatewan/core/data/app_database.dart';
import 'package:gatewan/core/security/database_key_manager.dart';
import 'package:gatewan/core/security/secret_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the app database with the key stored in the secure store.
class DatabaseBootstrap {
  static const String databaseFileName = 'gatewan.db';

  /// On iOS the Keychain survives an uninstall, while the app database does
  /// not. When the database is missing on iOS, old secure-store entries are
  /// from a previous install and are removed before a new key is created.
  static Future<AppDatabase> open({
    SecretStore? secretStore,
    Future<Directory> Function()? supportDirectoryProvider,
    bool? isIOS,
  }) async {
    final directoryProvider =
        supportDirectoryProvider ?? getApplicationSupportDirectory;
    final directory = await directoryProvider();
    await directory.create(recursive: true);

    final store = secretStore ?? const FlutterSecureSecretStore();
    final databasePath = p.join(directory.path, databaseFileName);
    final ios = isIOS ?? Platform.isIOS;
    if (ios && !File(databasePath).existsSync()) {
      await store.deleteAll();
    }

    final keyManager = DatabaseKeyManager(store: store);
    final hexKey = await keyManager.loadOrCreateHexKey();

    return AppDatabase.open(path: databasePath, hexKey: hexKey);
  }
}
