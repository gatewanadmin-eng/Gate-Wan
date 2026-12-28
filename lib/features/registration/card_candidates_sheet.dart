import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/core/registration/card_input_formatter.dart';
import 'package:gatewan/core/registration/card_number.dart';
import 'package:gatewan/features/registration/registration_style.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the digit candidates found by OCR or QR. The user chooses one, or
/// goes to manual entry. Returns the raw digits, or null when cancelled.
Future<String?> showCardCandidatesSheet(
  BuildContext context, {
  required List<CardCandidate> candidates,
}) {
  final l10n = AppLocalizations.of(context);
  final t = AppTextScope.of(context);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final candidateItems = candidates;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: regBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                t.text(l10n.regCardCandidatesTitle),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: regTextDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.text(l10n.regCardCandidatesHelp),
                style: const TextStyle(
                  fontSize: 13,
                  color: regTextMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              if (candidateItems.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    t.text(l10n.regCardNoneFound),
                    style: const TextStyle(color: regWarning),
                  ),
                )
              else
                ...candidateItems.map((candidate) {
                  final ok = candidate.plausible;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          Navigator.of(sheetContext).pop(candidate.raw),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: regBorder),
                          color: regBg,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              ok
                                  ? Icons.verified_rounded
                                  : Icons.help_outline_rounded,
                              color: ok ? regSuccess : regWarning,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    candidate.display,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.6,
                                      color: regTextDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.text(
                                      ok
                                          ? l10n.regCardCandidateVerified
                                          : l10n.regCardCandidateUnverified,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: ok ? regSuccess : regWarning,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: regTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final manual = await showManualCardDialog(context);
                    if (!context.mounted) return;
                    if (manual != null) {
                      Navigator.of(sheetContext).pop(manual);
                    }
                  },
                  icon: const Icon(Icons.keyboard_rounded),
                  label: Text(t.text(l10n.regCardManualEntry)),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Manual card entry. Formats four digits at a time while typing and stores
/// only raw digits. Returns null when cancelled or invalid.
Future<String?> showManualCardDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final t = AppTextScope.of(context);
  final controller = TextEditingController();
  String? error;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(t.text(l10n.regAddCard)),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              inputFormatters: const [CardNumberInputFormatter()],
              decoration: regInputDecoration(
                dialogContext,
                label: t.text(l10n.regCardNumber),
                icon: Icons.credit_card_rounded,
                errorText: error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t.text(l10n.cancelButton)),
              ),
              FilledButton(
                onPressed: () {
                  final raw = rawCardDigits(controller.text);
                  if (!isPlausibleCardNumber(raw)) {
                    setState(() => error = t.text(l10n.regCardInvalid));
                    return;
                  }
                  Navigator.of(dialogContext).pop(raw);
                },
                child: Text(t.text(l10n.regAddCard)),
              ),
            ],
          );
        },
      );
    },
  ).whenComplete(controller.dispose);
}
