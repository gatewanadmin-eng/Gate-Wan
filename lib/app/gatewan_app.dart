import 'package:gatewan/core/data/foundation_status.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/startup/foundation_page.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget of Gate Wan.
class GateWanApp extends StatelessWidget {
  const GateWanApp({super.key, required this.status, this.locale});

  final FoundationStatus status;

  /// Optional locale override. When null, the system locale is used.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    const brandBlue = Color(0xFF0B3EA2);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: brandBlue),
        useMaterial3: true,
      ),
      home: FoundationPage(status: status),
    );
  }
}
