import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/format/local_formatting.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/language/language_settings_page.dart';
import 'package:material_ui/material_ui.dart';

/// Minimal home after login: one-time welcome, language settings and logout.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowWelcome());
  }

  Future<void> _maybeShowWelcome() async {
    if (!mounted || !widget.controller.welcomePending) return;
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    widget.controller.markWelcomeShown();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.text(l10n.welcome)),
        content: Text(t.text(l10n.accountActive)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.text(l10n.closeButton)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final language = controller.catalog.language(t.language);
    final languageName = language?.nameFor(t.language) ?? t.language;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.text(l10n.homeTitle)),
        actions: [
          IconButton(
            tooltip: t.text(l10n.languageAndTranslation),
            icon: const Icon(Icons.language_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LanguageSettingsPage(controller: controller),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: const Icon(Icons.person_outline_rounded),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.text(l10n.profile),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(t.text(l10n.accountActive)),
                  const SizedBox(height: 8),
                  Text(
                    t.template(l10n.languageCurrent('{language}'), {
                      'language': languageName,
                    }),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: Text(t.text(l10n.languageAndTranslation)),
              subtitle: Text(languageName),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LanguageSettingsPage(controller: controller),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline_rounded),
              title: Text(t.text(l10n.userPanel)),
              subtitle: Text(
                LocalFormatting.date(DateTime.now(), t.language),
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: controller.signOut,
            icon: const Icon(Icons.logout_rounded),
            label: Text(t.text(l10n.logout)),
          ),
          const SizedBox(height: 20),
          Text(
            t.text(l10n.dataDeletionNotice, legal: true),
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
