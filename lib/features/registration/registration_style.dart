import 'package:material_ui/material_ui.dart';

/// Visual tokens for the registration flow (navy + teal, light surfaces).
const Color regNavy = Color(0xFF0A2342);
const Color regBlue = Color(0xFF14508C);
const Color regTeal = Color(0xFF0E9FB2);
const Color regBg = Color(0xFFF2F6FB);
const Color regTextDark = Color(0xFF10233B);
const Color regTextMuted = Color(0xFF5B6E85);
const Color regBorder = Color(0xFFDCE6F0);
const Color regSuccess = Color(0xFF1B8A5A);
const Color regWarning = Color(0xFFB26A00);
const Color regDanger = Color(0xFFB3261E);

/// Shared page frame: gradient header with progress, scrollable body, action bar.
class RegPageShell extends StatelessWidget {
  const RegPageShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.step,
    required this.totalSteps,
    required this.child,
    this.footer,
    this.onBack,
    this.showProgress = true,
  });

  final String title;
  final String? subtitle;
  final int step;
  final int totalSteps;
  final Widget child;
  final Widget? footer;
  final VoidCallback? onBack;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: regBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [regNavy, regBlue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (onBack != null)
                        IconButton(
                          onPressed: onBack,
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (showProgress)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${step + 1} / $totalSteps',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (showProgress) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (step + 1) / totalSteps,
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        valueColor: const AlwaysStoppedAnimation(regTeal),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: child,
              ),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: regBorder)),
                ),
                child: SafeArea(top: false, child: footer!),
              ),
          ],
        ),
      ),
    );
  }
}

class RegCard extends StatelessWidget {
  const RegCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: regBorder),
        boxShadow: [
          BoxShadow(
            color: regNavy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// White text field with navy borders.
InputDecoration regInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  IconData? icon,
  String? errorText,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: errorText,
    filled: true,
    fillColor: Colors.white,
    prefixIcon: icon == null ? null : Icon(icon, color: regBlue),
    labelStyle: const TextStyle(color: regTextMuted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: regBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: regBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: regTeal, width: 1.6),
    ),
  );
}

/// Primary and secondary action buttons for the form footer.
class RegButtons extends StatelessWidget {
  const RegButtons({
    super.key,
    required this.nextLabel,
    required this.onNext,
    this.backLabel,
    this.onBack,
    this.busy = false,
    this.nextEnabled = true,
  });

  final String nextLabel;
  final VoidCallback? onNext;
  final String? backLabel;
  final VoidCallback? onBack;
  final bool busy;
  final bool nextEnabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null && backLabel != null) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: busy ? null : onBack,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: const BorderSide(color: regBorder),
                foregroundColor: regNavy,
              ),
              child: Text(backLabel!),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: (busy || !nextEnabled) ? null : onNext,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: regBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    nextLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ],
    );
  }
}

class RegCheckTile extends StatelessWidget {
  const RegCheckTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              onChanged: onChanged == null
                  ? null
                  : (v) => onChanged!(v ?? false),
              activeColor: regBlue,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: regTextDark,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
