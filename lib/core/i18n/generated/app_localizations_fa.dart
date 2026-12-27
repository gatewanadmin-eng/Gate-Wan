// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'Gate Wan';

  @override
  String get foundationReady => 'پایه پروژه آماده است.';

  @override
  String get foundationError => 'برنامه نتوانست حافظه محلی را آماده کند.';

  @override
  String coreVersionLabel(String version) {
    return 'نسخه هسته: $version';
  }
}
