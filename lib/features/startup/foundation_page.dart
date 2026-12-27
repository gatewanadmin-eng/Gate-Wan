import 'package:gatewan/core/data/foundation_status.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Minimal foundation screen. The full startup flow is built in the next step.
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key, required this.status});

  final FoundationStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final coreVersion = status.coreVersion;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/brand/gatewan_logo.jpg',
                    width: 160,
                    height: 160,
                    fit: BoxFit.contain,
                    semanticLabel: l10n.appTitle,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.appTitle,
                    style: textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    status.isReady
                        ? l10n.foundationReady
                        : l10n.foundationError,
                    textAlign: TextAlign.center,
                  ),
                  if (status.isReady && coreVersion != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.coreVersionLabel(coreVersion),
                      style: textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
