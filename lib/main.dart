import 'package:gatewan/app/gatewan_app.dart';
import 'package:gatewan/core/data/database_bootstrap.dart';
import 'package:gatewan/core/data/foundation_status.dart';
import 'package:gatewan/src/rust/api/foundation.dart';
import 'package:gatewan/src/rust/frb_generated.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FoundationStatus status;
  try {
    await RustLib.init();
    final version = coreVersion();
    final database = await DatabaseBootstrap.open();
    try {
      status = FoundationStatus.ready(
        coreVersion: version,
        cipherVersion: database.cipherVersion,
      );
    } finally {
      database.close();
    }
  } catch (_) {
    status = const FoundationStatus.failed();
  }

  runApp(GateWanApp(status: status));
}
