import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/format/local_formatting.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/language/country_picker_page.dart';
import 'package:gatewan/features/language/language_picker_page.dart';
import 'package:gatewan/features/language/model_download_page.dart';
import 'package:material_ui/material_ui.dart';

class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppTextScope.of(context).text(
            AppLocalizations.of(context).languageAndTranslation,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([controller, controller.text]),
        builder: (context, _) {
          final t = AppTextScope.of(context);
          final l10n = AppLocalizations.of(context);
          final language = controller.catalog.language(t.language);
          final country = controller.selectedCountry;
          final recommendation = controller.recommendation;
          final languageName = language?.nameFor(t.language) ?? t.language;
          final supported = controller.text.supportsLanguage(t.language);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.text(l10n.languageTitle),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.template(l10n.languageCurrent('{language}'), {
                          'language': languageName,
                        }),
                      ),
                      if (!supported) ...[
                        const SizedBox(height: 8),
                        Text(
                          t.text(l10n.languageUnsupportedByModel),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                LanguagePickerPage(controller: controller),
                          ),
                        ),
                        child: Text(t.text(l10n.chooseLanguage)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.text(l10n.countryAndModel),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        country == null
                            ? t.text(l10n.countryNotSelected)
                            : country.nameFor(t.language),
                      ),
                      if (country != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          t.template(l10n.officialLanguages('{languages}'), {
                            'languages': controller.catalog
                                .officialLanguages(country)
                                .map((l) => l.nameFor(t.language))
                                .join(', '),
                          }),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CountryPickerPage(controller: controller),
                          ),
                        ),
                        child: Text(t.text(l10n.chooseCountry)),
                      ),
                      if (recommendation != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          t.template(l10n.recommendedModel('{model}', '{size}'), {
                            'model': recommendation.model.name,
                            'size': LocalFormatting.megabytes(
                              recommendation.model.totalBytes,
                              t.language,
                            ),
                          }),
                        ),
                        if (recommendation.unsupportedLanguages.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            t.template(l10n.partialCoverage('{languages}'), {
                              'languages': recommendation.unsupportedLanguages
                                  .map((code) =>
                                      controller.catalog
                                          .language(code)
                                          ?.nameFor(t.language) ??
                                      code)
                                  .join(', '),
                            }),
                          ),
                          const SizedBox(height: 4),
                          Text(t.text(l10n.unsupportedFallbackNotice)),
                        ],
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ModelDownloadPage(controller: controller),
                            ),
                          ),
                          child: Text(t.text(l10n.downloadModel)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                t.text(l10n.dataDeletionNotice, legal: true),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}
