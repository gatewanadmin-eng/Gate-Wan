// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gate Wan';

  @override
  String get foundationReady => 'Project foundation is ready.';

  @override
  String get foundationError => 'The app could not prepare local storage.';

  @override
  String coreVersionLabel(String version) {
    return 'Core version: $version';
  }
}
