import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/core/models/translation_data.dart';
import 'package:material_ui/material_ui.dart';

class CountryPickerPage extends StatefulWidget {
  const CountryPickerPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<CountryPickerPage> createState() => _CountryPickerPageState();
}

class _CountryPickerPageState extends State<CountryPickerPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final countries = widget.controller.catalog.searchCountries(_query, t.language);
    return Scaffold(
      appBar: AppBar(title: Text(t.text(l10n.chooseCountry))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: t.text(l10n.countrySearchHint),
                prefixIcon: const Icon(Icons.search_rounded),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: countries.length,
              itemBuilder: (context, index) {
                final country = countries[index];
                final selected = country.iso2 == widget.controller.selectedCountryCode;
                return ListTile(
                  leading: Text(
                    country.flagOrCode,
                    style: const TextStyle(fontSize: 22),
                  ),
                  title: Text(country.nameFor(t.language)),
                  subtitle: Text(
                    controllerOfficialLanguages(
                      widget.controller.catalog,
                      country,
                      t.language,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () {
                    widget.controller.selectCountry(country.iso2);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String controllerOfficialLanguages(
    LanguageCatalog catalog,
    CountryInfo country,
    String uiLanguage,
  ) {
    return catalog
        .officialLanguages(country)
        .map((l) => l.nameFor(uiLanguage))
        .join(', ');
  }
}
