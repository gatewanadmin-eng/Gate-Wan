import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/i18n/locale_controller.dart';
import 'features/translation/translation_page.dart';
import 'l10n/gen/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final localeController = await LocaleController.load();
  runApp(GateWanApp(localeController: localeController));
}

class GateWanApp extends StatefulWidget {
  const GateWanApp({super.key, this.localeController});

  final LocaleController? localeController;

  @override
  State<GateWanApp> createState() => _GateWanAppState();
}

class _GateWanAppState extends State<GateWanApp> {
  late final LocaleController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.localeController == null;
    _controller = widget.localeController ?? LocaleController();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A5F)),
            useMaterial3: true,
          ),
          locale: _controller.appLocale,
          supportedLocales: supportedUiLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: StartPage(localeController: _controller),
        );
      },
    );
  }
}

class StartPage extends StatelessWidget {
  const StartPage({super.key, required this.localeController});

  final LocaleController localeController;

  Future<void> _chooseLanguage(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final selected = await showDialog<Object>(
      context: context,
      builder: (context) {
        final current = localeController.override;
        return SimpleDialog(
          title: Text(l10n.language),
          children: [
            RadioListTile<String?>(
              value: null,
              groupValue: current?.languageCode,
              onChanged: (_) => Navigator.pop(context, 'system'),
              title: Text(l10n.languageSystem),
            ),
            RadioListTile<String?>(
              value: 'en',
              groupValue: current?.languageCode,
              onChanged: (_) => Navigator.pop(context, const Locale('en')),
              title: Text(l10n.languageEnglish),
            ),
            RadioListTile<String?>(
              value: 'fa',
              groupValue: current?.languageCode,
              onChanged: (_) => Navigator.pop(context, const Locale('fa')),
              title: Text(l10n.languagePersian),
            ),
          ],
        );
      },
    );
    if (selected == null) return;
    if (selected == 'system') {
      await localeController.setOverride(null);
    } else if (selected is Locale) {
      await localeController.setOverride(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.language,
            icon: const Icon(Icons.language),
            onPressed: () => _chooseLanguage(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/brand/gatewan_logo.jpg', width: 160),
                const SizedBox(height: 24),
                Text(
                  l10n.slogan,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () {},
                      child: Text(l10n.logIn),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () {},
                      child: Text(l10n.signUp),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TranslationPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.translate),
                  label: Text(l10n.translationTitle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
