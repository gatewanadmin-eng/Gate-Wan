import 'dart:ui' show PlatformDispatcher;

import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/startup/startup_pages.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget of Gate Wan.
class GateWanApp extends StatelessWidget {
  const GateWanApp({
    super.key,
    this.controller,
    this.startupFailed = false,
    this.locale,
  });

  final AppController? controller;
  final bool startupFailed;

  /// Optional locale override for base texts (fa/en).
  final Locale? locale;

  static const brandBlue = Color(0xFF0B3EA2);

  @override
  Widget build(BuildContext context) {
    final app = controller;
    if (app == null) {
      return _StartupFailureApp(locale: locale);
    }
    return AppTextScope(
      controller: app.text,
      child: AnimatedBuilder(
        animation: Listenable.merge([app, app.text]),
        builder: (context, _) {
          final language = app.text.language;
          final materialLocale = language == 'fa'
              ? const Locale('fa')
              : const Locale('en');
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) =>
                AppLocalizations.of(context).appTitle,
            locale: locale ?? materialLocale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: brandBlue),
              useMaterial3: true,
              fontFamily: language == 'fa' ? 'Vazirmatn' : 'NotoSans',
              fontFamilyFallback: const ['Vazirmatn', 'NotoSans'],
            ),
            builder: (context, child) {
              final offline = app.booted && app.connectivity.isOffline;
              return Directionality(
                textDirection: app.text.isRtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: Stack(
                  children: [
                    if (child != null) child,
                    if (offline)
                      Positioned.fill(
                        child: Material(
                          color: Colors.white,
                          child: OfflinePage(controller: app),
                        ),
                      ),
                  ],
                ),
              );
            },
            home: StartupRoot(controller: app),
          );
        },
      ),
    );
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({this.locale});

  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final system = PlatformDispatcher.instance.locale.languageCode;
    final fa = (locale?.languageCode ?? system) == 'fa';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale ?? Locale(fa ? 'fa' : 'en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: GateWanApp.brandBlue),
        useMaterial3: true,
        fontFamily: 'Vazirmatn',
        fontFamilyFallback: const ['Vazirmatn', 'NotoSans'],
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/brand/gatewan_logo.jpg', height: 96),
                  const SizedBox(height: 24),
                  Text(
                    AppLocalizations.of(context).foundationError,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
