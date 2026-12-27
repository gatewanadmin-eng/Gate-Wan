import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/core/security/auth_service.dart';
import 'package:gatewan/features/language/language_settings_page.dart';
import 'package:material_ui/material_ui.dart';

/// First screen for a registered user. White background, logo and "ورود".
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _busy = false;
  AuthError? _error;

  Future<void> _login() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.signIn(l10n.loginDeviceLockReason);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.error);
    } catch (_) {
      if (mounted) setState(() => _error = AuthError.failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorText(AppLocalizations l10n, AuthError error) {
    return switch (error) {
      AuthError.cancelled => l10n.loginCancelled,
      AuthError.credentialsMissing => l10n.credentialsMissing,
      AuthError.failed => l10n.loginFailed,
      AuthError.notRegistered => l10n.credentialsMissing,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final error = _error;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: t.text(l10n.languageAndTranslation),
            icon: const Icon(Icons.language_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    LanguageSettingsPage(controller: widget.controller),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/brand/gatewan_logo.jpg', height: 120),
                const SizedBox(height: 16),
                Text(
                  t.text(l10n.appTitle),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  t.text(l10n.appSubtitle),
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _login,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            t.text(l10n.loginButton),
                            style: const TextStyle(fontSize: 17),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  t.text(l10n.loginHint),
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    t.text(_errorText(l10n, error)),
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 28),
                Text(
                  t.text(l10n.dataDeletionNotice, legal: true),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entry point of the first run when no account exists on this device yet.
/// The registration form itself belongs to the next step.
class RegistrationEntryPage extends StatelessWidget {
  const RegistrationEntryPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(t.text(l10n.firstRunTitle)),
        actions: [
          IconButton(
            tooltip: t.text(l10n.languageAndTranslation),
            icon: const Icon(Icons.language_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    LanguageSettingsPage(controller: controller),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/brand/gatewan_logo.jpg', height: 104),
              const SizedBox(height: 20),
              Text(
                t.text(l10n.firstRunTitle),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                t.text(l10n.firstRunBody),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Text(
                t.text(l10n.dataDeletionNotice, legal: true),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
