import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/features/auth/login_page.dart';
import 'package:gatewan/features/registration/registration_form_page.dart';
import 'package:gatewan/features/home/home_page.dart';
import 'package:material_ui/material_ui.dart';

/// Picks the screen for the current app state.
class StartupRoot extends StatelessWidget {
  const StartupRoot({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (!controller.booted) {
          return const LoadingPage();
        }
        if (!controller.connectivity.isOnline) {
          return const CheckingConnectionPage();
        }
        if (!controller.auth.isRegistered) {
          return RegistrationFormPage(controller: controller);
        }
        if (!controller.auth.signedIn) {
          return LoginPage(controller: controller);
        }
        return HomePage(controller: controller);
      },
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/brand/gatewan_logo.jpg', height: 104),
            const SizedBox(height: 20),
            Text(
              t.text(l10n.appTitle),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 14),
            Text(t.text(l10n.loading)),
          ],
        ),
      ),
    );
  }
}

class CheckingConnectionPage extends StatelessWidget {
  const CheckingConnectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 14),
            Text(t.text(l10n.checkingConnection)),
          ],
        ),
      ),
    );
  }
}

/// Full-screen offline gate. Shown above every route while offline.
class OfflinePage extends StatelessWidget {
  const OfflinePage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final connectivity = controller.connectivity;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 72,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                t.text(l10n.offlineTitle),
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                t.text(l10n.offlineMessage),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              AnimatedBuilder(
                animation: connectivity,
                builder: (context, _) => FilledButton.icon(
                  onPressed: connectivity.openingPanel
                      ? null
                      : () => connectivity.connect(),
                  icon: connectivity.openingPanel
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_rounded),
                  label: Text(
                    t.text(
                      connectivity.openingPanel
                          ? l10n.connectOpening
                          : l10n.connectButton,
                    ),
                  ),
                ),
              ),
              if (connectivity.showManualHelp) ...[
                const SizedBox(height: 20),
                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      t.text(l10n.manualConnectHelp),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                t.text(l10n.checkingConnection),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
