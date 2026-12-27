import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class LanguagePickerPage extends StatefulWidget {
  const LanguagePickerPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<LanguagePickerPage> createState() => _LanguagePickerPageState();
}

class _LanguagePickerPageState extends State<LanguagePickerPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final languages = widget.controller.catalog.searchLanguages(_query, t.language);
    return Scaffold(
      appBar: AppBar(title: Text(t.text(l10n.chooseLanguage))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: t.text(l10n.languageSearchHint),
                prefixIcon: const Icon(Icons.search_rounded),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: languages.length,
              itemBuilder: (context, index) {
                final language = languages[index];
                final selected = language.code == t.language;
                return ListTile(
                  leading: Text(
                    language.code.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  title: Text(language.nameFor(t.language)),
                  subtitle: Text(language.native),
                  trailing: selected
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () {
                    final supported = widget.controller.text.supportsLanguage(
                      language.code,
                    );
                    if (!supported) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(t.text(l10n.languageNeedsModel)),
                        ),
                      );
                    }
                    widget.controller.setLanguage(language.code);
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
}
