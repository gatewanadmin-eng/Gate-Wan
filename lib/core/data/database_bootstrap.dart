import 'dart:io';

import 'package:gatewan/core/data/app_database.dart';
import 'package:gatewan/core/security/database_key_manager.dart';
import 'package:gatewan/core/security/secret_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the app database with the key stored in the secure store.
class DatabaseBootstrap {
  static const String databaseFileName = 'gatewan.db';

  static Future<AppDatabase> open({
    SecretStore? secretStore,
    Future<Directory> Function()? supportDirectoryProvider,
  }) async {
    final directoryProvider =
        supportDirectoryProvider ?? getApplicationSupportDirectory;
    final directory = await directoryProvider();
    await directory.create(recursive: true);

    final keyManager = DatabaseKeyManager(
      store: secretStore ?? const FlutterSecureSecretStore(),
    );
    final hexKey = await keyManager.loadOrCreateHexKey();

    return AppDatabase.open(
      path: p.join(directory.path, databaseFileName),
      hexKey: hexKey,
    );
  }
}
