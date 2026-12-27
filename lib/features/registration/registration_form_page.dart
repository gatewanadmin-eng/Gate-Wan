import 'package:gatewan/app/app_controller.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Eight-page first-run registration form.
class RegistrationFormPage extends StatefulWidget {
  const RegistrationFormPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<RegistrationFormPage> createState() => _RegistrationFormPageState();
}

class _RegistrationFormPageState extends State<RegistrationFormPage> {
  final _pageController = PageController();
  int _page = 0;
  static const _totalPages = 8;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _secretController = TextEditingController();

  String? _countryIso2;
  String? _languageCode;
  bool _biometricConsent = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _back() {
    if (_page > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final secret = _secretController.text.trim();
      if (secret.isEmpty) {
        throw Exception('missing secret');
      }
      await widget.controller.auth.createAccount(loginSecret: secret);
      widget.controller.selectCountry(_countryIso2 ?? 'IR');
      if (_languageCode != null) {
        widget.controller.setLanguage(_languageCode!);
      }
      await widget.controller.signIn('Registration complete');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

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
        leading: _page > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _back,
              )
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_page + 1) / _totalPages),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _pageShell(
                    context,
                    title: t.text(l10n.firstRunTitle),
                    child: Text(t.text(l10n.firstRunBody)),
                  ),
                  _pageShell(
                    context,
                    title: 'Full name',
                    child: TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Full name'),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Country',
                    child: TextField(
                      onChanged: (v) => _countryIso2 = v.toUpperCase(),
                      decoration: const InputDecoration(
                        labelText: 'Country ISO code (e.g. IR)',
                      ),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Language',
                    child: TextField(
                      onChanged: (v) => _languageCode = v.toLowerCase(),
                      decoration: const InputDecoration(
                        labelText: 'Language code (e.g. fa, en)',
                      ),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Phone',
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone number'),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Secret',
                    child: TextField(
                      controller: _secretController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Login secret (stored securely)',
                      ),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Biometric',
                    child: SwitchListTile(
                      title: const Text('Allow biometric login'),
                      value: _biometricConsent,
                      onChanged: (v) => setState(() => _biometricConsent = v),
                    ),
                  ),
                  _pageShell(
                    context,
                    title: 'Review',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Name: ${_nameController.text}'),
                        Text('Country: ${_countryIso2 ?? '-'}'),
                        Text('Language: ${_languageCode ?? '-'}'),
                        Text('Phone: ${_phoneController.text}'),
                        if (_error != null)
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting ? null : _back,
                        child: const Text('Back'),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submitting
                          ? null
                          : (_page < _totalPages - 1 ? _next : _submit),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_page < _totalPages - 1 ? 'Next' : 'Submit'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageShell(BuildContext context, {required String title, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Expanded(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }
}