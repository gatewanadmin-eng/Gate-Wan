import 'package:flutter/scheduler.dart';
import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/data/database_bootstrap.dart';
import 'package:gatewan/core/device/hardware.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:gatewan/core/network/connectivity.dart';
import 'package:gatewan/core/security/auth_service.dart';
import 'package:gatewan/core/security/secret_store.dart';
import 'package:gatewan/core/translation/model_download.dart';
import 'package:gatewan/core/translation/model_manager.dart';
import 'package:gatewan/core/translation/translation_engine.dart';
import 'package:gatewan/core/face/face_math_bridge.dart';
import 'package:gatewan/src/rust/frb_generated.dart';
import 'package:gatewan/app/gatewan_app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppController? controller;
  try {
    await RustLib.init();
    markRustReady();

    final db = await DatabaseBootstrap.open();
    final supportDirectory = await getApplicationSupportDirectory();
    final catalog = await LanguageCatalog.loadFromAssets();
    final manifest = await ModelManifest.loadFromAssets();
    final hardware = await const PlatformHardwareProbe().read();
    final tier = selectGraphicsTier(hardware);
    final engine = const RustTranslationEngine();
    final threads = tier == GraphicsTier.low ? 2 : 4;
    final modelManager = ModelManager(
      manifest: manifest,
      catalog: catalog,
      db: db,
      supportDirectory: supportDirectory,
      engine: engine,
      threads: threads,
    );
    final secretStore = const FlutterSecureSecretStore();
    final auth = AuthService(
      db: db,
      secretStore: secretStore,
      deviceLock: LocalAuthDeviceLock(),
    );
    final connectivity = ConnectivityController(
      probe: HttpConnectivityProbe(),
      panelOpener: PlatformInternetPanelOpener(),
      endpoints: parseProbeEndpoints(db.readMeta('connectivity.endpoints.v1')),
    );
    final graphics = GraphicsQualityController(initialTier: tier);
    final download = ModelDownloadController(
      manager: modelManager,
      diskSpace: const PluginDiskSpaceProbe(),
    );

    controller = AppController(
      db: db,
      catalog: catalog,
      manifest: manifest,
      hardware: hardware,
      graphics: graphics,
      auth: auth,
      connectivity: connectivity,
      engine: engine,
      modelManager: modelManager,
      download: download,
      supportDirectoryPath: supportDirectory.path,
    );
    await controller.initialize();

    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final timing in timings) {
        graphics.recordFrame(timing.totalSpan);
      }
    });
  } catch (error, stackTrace) {
    debugPrint('Gate Wan startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    controller = null;
  }

  runApp(
    GateWanApp(controller: controller, startupFailed: controller == null),
  );
}
