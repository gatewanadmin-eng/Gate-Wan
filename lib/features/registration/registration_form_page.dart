import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:gatewan/app/app_controller.dart';
import 'package:liveness_edge_flutter/liveness_edge_flutter.dart'
    show LivenessResult;
import 'package:gatewan/core/device/hardware.dart' show GraphicsTier;
import 'package:gatewan/core/face/face_model_installer.dart';
import 'package:gatewan/core/face/face_verification.dart';
import 'package:gatewan/core/i18n/app_text.dart';
import 'package:gatewan/core/i18n/generated/app_localizations.dart';
import 'package:gatewan/core/registration/card_number.dart';
import 'package:gatewan/core/registration/card_ocr_service.dart';
import 'package:gatewan/core/registration/document_ocr_service.dart';
import 'package:gatewan/core/registration/postal_code.dart';
import 'package:gatewan/core/registration/registration_data.dart';
import 'package:gatewan/features/language/country_picker_page.dart';
import 'package:gatewan/features/registration/card_candidates_sheet.dart';
import 'package:gatewan/features/registration/card_scan_page.dart';
import 'package:gatewan/features/registration/face_verify_page.dart';
import 'package:gatewan/features/registration/liveness_page.dart';
import 'package:gatewan/features/registration/qr_scan_page.dart';
import 'package:gatewan/features/registration/registration_style.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Seven-step registration form (phase 1 prompt, sections 6 to 14).
///
/// Data stays in the encrypted local database. Bank card numbers are stored as
/// raw digits (no spaces, no dashes). The face step runs the liveness challenge
/// first and then compares the live face with the identity document face.
class RegistrationFormPage extends StatefulWidget {
  const RegistrationFormPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<RegistrationFormPage> createState() => _RegistrationFormPageState();
}

class _RegistrationFormPageState extends State<RegistrationFormPage> {
  static const _draftKey = 'registration.draft.v1';
  static const _totalSteps = 7;

  static const Map<String, String> _dialCodes = {
    'IR': '+98',
    'US': '+1',
    'CA': '+1',
    'GB': '+44',
    'DE': '+49',
    'FR': '+33',
    'TR': '+90',
    'AE': '+971',
    'SA': '+966',
    'PK': '+92',
    'IN': '+91',
    'CN': '+86',
    'RU': '+7',
    'JP': '+81',
    'BR': '+55',
  };

  int _page = 0;
  bool _busy = false;
  String? _error;

  final _first = TextEditingController();
  final _last = TextEditingController();
  final _father = TextEditingController();
  final _birth = TextEditingController();
  final _education = TextEditingController();
  final _job = TextEditingController();
  final _requestedJob = TextEditingController();
  final _problem = TextEditingController();
  final _docType = TextEditingController();
  final _docNumber = TextEditingController();
  final _postal = TextEditingController();
  final _homeAddress = TextEditingController();
  final _workAddress = TextEditingController();
  final _secret = TextEditingController();
  final List<TextEditingController> _phones = [];
  final List<TextEditingController> _phoneCodes = [];

  String? _countryIso2;
  String _employmentStatus = '';
  String _docImagePath = '';
  List<String> _cards = [];
  bool _cardsConsent = false;
  bool _biometricConsent = false;
  bool _finalConsent = false;
  FaceVerificationResult? _faceResult;
  DocumentOcrResult? _docOcrResult;
  List<DocumentFieldMismatch> _docOcrMismatches = const [];

  @override
  void initState() {
    super.initState();
    _countryIso2 = widget.controller.selectedCountryCode;
    _loadDraft();
    if (_phones.isEmpty) _addPhoneField();
  }

  void _loadDraft() {
    try {
      final raw = widget.controller.db.readMeta(_draftKey);
      if (raw == null || raw.isEmpty) return;
      final data = RegistrationData.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      _countryIso2 = data.countryIso2.isEmpty ? _countryIso2 : data.countryIso2;
      _first.text = data.firstName;
      _last.text = data.lastName;
      _father.text = data.fatherName;
      _birth.text = data.birthDateIso;
      _education.text = data.education;
      _employmentStatus = data.employmentStatus;
      _job.text = data.job;
      _requestedJob.text = data.requestedJob;
      _problem.text = data.problemReport;
      _docType.text = data.documentType;
      _docNumber.text = data.documentNumber;
      if (data.documentImagePath.isNotEmpty &&
          File(data.documentImagePath).existsSync()) {
        _docImagePath = data.documentImagePath;
      }
      _postal.text = data.postalCode;
      _homeAddress.text = data.homeAddress;
      _workAddress.text = data.workAddress;
      _cards = List<String>.from(data.cards);
      _cardsConsent = data.cardsConsent;
      _biometricConsent = data.biometricConsent;
      _phones.clear();
      _phoneCodes.clear();
      for (final phone in data.phones) {
        final number = TextEditingController(text: phone.number);
        final code = TextEditingController(
          text: phone.countryCode.isEmpty ? _defaultCode() : phone.countryCode,
        );
        _phones.add(number);
        _phoneCodes.add(code);
      }
    } catch (_) {
      // A broken draft is ignored and the form starts clean.
    }
  }

  String _defaultCode() {
    final iso = _countryIso2;
    if (iso == null) return '+';
    return _dialCodes[iso] ?? '+';
  }

  @override
  void dispose() {
    for (final c in [
      _first,
      _last,
      _father,
      _birth,
      _education,
      _job,
      _requestedJob,
      _problem,
      _docType,
      _docNumber,
      _postal,
      _homeAddress,
      _workAddress,
      _secret,
    ]) {
      c.dispose();
    }
    for (final c in _phones) {
      c.dispose();
    }
    for (final c in _phoneCodes) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPhoneField() {
    _phones.add(TextEditingController());
    _phoneCodes.add(TextEditingController(text: _defaultCode()));
  }

  RegistrationData _collectData() {
    return RegistrationData(
      countryIso2: _countryIso2 ?? '',
      education: _education.text.trim(),
      employmentStatus: _employmentStatus,
      job: _job.text.trim(),
      requestedJob: _requestedJob.text.trim(),
      problemReport: _problem.text.trim(),
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      fatherName: _father.text.trim(),
      birthDateIso: _birth.text.trim(),
      documentType: _docType.text.trim(),
      documentNumber: _docNumber.text.trim(),
      documentImagePath: _docImagePath,
      phones: [
        for (var i = 0; i < _phones.length; i++)
          if (rawPhoneDigits(_phones[i].text).isNotEmpty)
            RegistrationPhone(
              countryCode: _phoneCodes[i].text.trim(),
              number: rawPhoneDigits(_phones[i].text),
            ),
      ],
      cards: List<String>.from(_cards),
      postalCode: _postal.text.trim(),
      homeAddress: _homeAddress.text.trim(),
      workAddress: _workAddress.text.trim(),
      biometricConsent: _biometricConsent,
      faceLivenessPassed: _faceResult != null,
      faceMatchScore: _faceResult?.score,
      faceMatchOutcome: _faceResult?.outcome.name ?? '',
      cardsConsent: _cardsConsent,
    );
  }

  void _saveDraft() {
    try {
      widget.controller.db.writeMeta(
        _draftKey,
        jsonEncode(_collectData().toJson()),
      );
    } catch (_) {
      // Saving a draft is best-effort.
    }
  }

  String rawPhoneDigits(String input) {
    final normalized = normalizeDigits(input);
    return normalized.replaceAll(RegExp(r'[^0-9]'), '');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validatePage(AppLocalizations l10n, AppTextController t) {
    switch (_page) {
      case 1:
        if (_countryIso2 == null ||
            _first.text.trim().isEmpty ||
            _last.text.trim().isEmpty ||
            _birth.text.trim().isEmpty) {
          _snack(t.text(l10n.regMissingFields));
          return false;
        }
        return true;
      case 2:
        if (_postal.text.trim().isNotEmpty &&
            !const PostalCodeValidator().isValid(
              _countryIso2 ?? '',
              _postal.text.trim(),
            )) {
          _snack(t.text(l10n.regPostalInvalid));
          return false;
        }
        return true;
      case 3:
        if (_docType.text.trim().isEmpty ||
            _docNumber.text.trim().isEmpty ||
            _docImagePath.isEmpty ||
            !File(_docImagePath).existsSync()) {
          _snack(t.text(l10n.regDocumentRequired));
          return false;
        }
        return true;
      case 4:
        if (_cards.isNotEmpty && !_cardsConsent) {
          _snack(t.text(l10n.regCardConsent));
          return false;
        }
        return true;
      case 5:
        if (!_biometricConsent ||
            _faceResult == null ||
            _faceResult!.outcome != FaceMatchOutcome.match) {
          _snack(t.text(l10n.regFaceFailed));
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  Future<void> _next() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_page == _totalSteps - 1) {
      await _submit();
      return;
    }
    if (!_validatePage(l10n, t)) return;
    _saveDraft();
    setState(() {
      _error = null;
      _page++;
    });
  }

  void _back() {
    if (_page == 0) return;
    _saveDraft();
    setState(() {
      _error = null;
      _page--;
    });
  }

  Future<void> _pickCountry() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CountryPickerPage(controller: widget.controller),
      ),
    );
    if (!mounted) return;
    final selected = widget.controller.selectedCountryCode;
    if (selected == null) return;
    final changed = selected != _countryIso2;
    setState(() {
      _countryIso2 = selected;
      if (changed) {
        final code = _defaultCode();
        for (final controller in _phoneCodes) {
          if (controller.text.trim() == '+' || controller.text.trim().isEmpty) {
            controller.text = code;
          }
        }
      }
    });
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_birth.text) ?? DateTime(now.year - 25);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _birth.text = picked.toIso8601String().split('T').first;
    });
  }

  Future<void> _pickDocumentImage() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2200,
        imageQuality: 92,
      );
      if (picked == null) return;
      final sourceFile = File(picked.path);
      if (await sourceFile.length() > maxDocumentBytes) {
        _snack(t.text(l10n.regDocumentTooLarge));
        return;
      }
      final bytes = await sourceFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        _snack(t.text(l10n.regDocumentPickerError));
        return;
      }
      // Re-encoding removes EXIF and location metadata (section 9).
      final upright = img.bakeOrientation(decoded);
      final dir = Directory(
        p.join(widget.controller.supportDirectoryPath, 'registration'),
      );
      dir.createSync(recursive: true);
      final target = File(p.join(dir.path, 'id_document.jpg'));
      await target.writeAsBytes(
        img.encodeJpg(upright, quality: 90),
        flush: true,
      );
      if (!mounted) return;
      setState(() {
        _docImagePath = target.path;
        _faceResult = null;
        _docOcrResult = null;
        _docOcrMismatches = const [];
      });
      _saveDraft();
    } catch (_) {
      _snack(t.text(l10n.regDocumentPickerError));
    }
  }

  Future<void> _runDocumentOcr() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_docImagePath.isEmpty || !File(_docImagePath).existsSync()) {
      _snack(t.text(l10n.regDocumentRequired));
      return;
    }
    setState(() => _busy = true);
    try {
      final service = const DocumentOcrService();
      final result = await service.recognize(_docImagePath);
      final mismatches = service.compare(
        result,
        formFirstName: _first.text.trim(),
        formLastName: _last.text.trim(),
        formDateOfBirth: _birth.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _docOcrResult = result;
        _docOcrMismatches = mismatches;
      });
      if (mismatches.isEmpty && result.hasAnyField) {
        _snack(t.text(l10n.regFacePassed));
      } else if (mismatches.isNotEmpty) {
        _snack(t.text(l10n.regFaceReview));
      }
    } catch (_) {
      if (!mounted) return;
      _snack(t.text(l10n.regDocumentPickerError));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCard(String raw) async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    final digits = rawCardDigits(raw);
    if (!isPlausibleCardNumber(digits)) {
      _snack(t.text(l10n.regCardInvalid));
      return;
    }
    if (_cards.contains(digits)) return;
    if (_cards.length >= maxSavedCards) {
      _snack(t.text(l10n.regCardLimit));
      return;
    }
    setState(() => _cards = [..._cards, digits]);
    _saveDraft();
  }

  Future<void> _showCandidates(List<CardCandidate> candidates) async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (candidates.isEmpty) {
      _snack(t.text(l10n.regCardNoneFound));
      return;
    }
    final chosen = await showCardCandidatesSheet(
      context,
      candidates: candidates,
    );
    if (chosen == null) return;
    await _saveCard(chosen);
  }

  Future<void> _recognizeCard(Uint8List bytes) async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (!mounted) return;
    setState(() => _busy = true);
    CardTextRecognizer? recognizer;
    try {
      final tempDir = await getTemporaryDirectory();
      recognizer = MlKitCardTextRecognizer();
      final text = await recognizer.recognizeImage(
        bytes,
        tempDirectory: tempDir.path,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await _showCandidates(extractCardCandidates(text));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(t.text(l10n.regCardNoneFound));
    } finally {
      final r = recognizer;
      if (r is MlKitCardTextRecognizer) {
        await r.close();
      }
    }
  }

  Future<void> _scanCardCamera() async {
    if (_cards.length >= maxSavedCards) {
      final l10n = AppLocalizations.of(context);
      final t = AppTextScope.of(context);
      _snack(t.text(l10n.regCardLimit));
      return;
    }
    final bytes = await Navigator.of(
      context,
    ).push<Uint8List>(MaterialPageRoute(builder: (_) => const CardScanPage()));
    if (bytes == null || !mounted) return;
    await _recognizeCard(bytes);
  }

  Future<void> _scanCardGallery() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_cards.length >= maxSavedCards) {
      _snack(t.text(l10n.regCardLimit));
      return;
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2200,
        imageQuality: 92,
      );
      if (picked == null || !mounted) return;
      final bytes = await File(picked.path).readAsBytes();
      await _recognizeCard(bytes);
    } catch (_) {
      _snack(t.text(l10n.regCardNoneFound));
    }
  }

  Future<void> _scanCardQr() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_cards.length >= maxSavedCards) {
      _snack(t.text(l10n.regCardLimit));
      return;
    }
    final payload = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    if (payload == null || !mounted) return;
    final candidates = parseCardQrPayload(payload);
    if (candidates.isEmpty) {
      final digits = normalizeDigits(payload).replaceAll(RegExp(r'[^0-9]'), '');
      _snack(
        t.text(
          digits.length >= 6 ? l10n.regCardQrNothing : l10n.regCardQrUnknown,
        ),
      );
      return;
    }
    await _showCandidates(candidates);
  }

  Future<void> _addCardManual() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_cards.length >= maxSavedCards) {
      _snack(t.text(l10n.regCardLimit));
      return;
    }
    final raw = await showManualCardDialog(context);
    if (raw == null) return;
    await _saveCard(raw);
  }

  Future<void> _runFaceStep() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (!_biometricConsent) {
      _snack(t.text(l10n.regFaceConsent));
      return;
    }
    final docFile = File(_docImagePath);
    if (_docImagePath.isEmpty || !docFile.existsSync()) {
      _snack(t.text(l10n.regDocumentRequired));
      return;
    }
    final liveness = await Navigator.of(context).push<LivenessResult>(
      MaterialPageRoute(builder: (_) => const LivenessPage()),
    );
    if (liveness?.imageBytes == null || !mounted) return;
    final docBytes = await docFile.readAsBytes();
    if (!mounted) return;
    final tempDir = await getTemporaryDirectory();
    if (!mounted) return;
    final installer = FaceModelInstaller(
      manifest: widget.controller.manifest,
      supportDirectoryPath: widget.controller.supportDirectoryPath,
    );
    final result = await Navigator.of(context).push<FaceVerificationResult>(
      MaterialPageRoute(
        builder: (_) => FaceVerifyPage(
          liveImageBytes: liveness!.imageBytes!,
          documentImageBytes: docBytes,
          installer: installer,
          tempDirectory: tempDir.path,
          threads: widget.controller.graphics.tier == GraphicsTier.low ? 2 : 4,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _faceResult = result);
    _saveDraft();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final t = AppTextScope.of(context);
    if (_secret.text.trim().isEmpty || !_finalConsent) {
      _snack(t.text(l10n.regMissingFields));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = _collectData();
      await widget.controller.auth.createAccount(
        loginSecret: _secret.text.trim(),
      );
      if (data.countryIso2.isNotEmpty) {
        widget.controller.selectCountry(data.countryIso2);
      }
      widget.controller.db.writeMeta(
        'registration.data.v1',
        jsonEncode(data.toJson()),
      );
      widget.controller.db.deleteMeta(_draftKey);
      await widget.controller.signIn('Registration complete');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = t.text(l10n.regSubmitError);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTextScope.of(context);
    final l10n = AppLocalizations.of(context);
    final (String title, String? subtitle) = switch (_page) {
      0 => (t.text(l10n.regWelcomeTitle), null),
      1 => (t.text(l10n.regStepCountry), null),
      2 => (t.text(l10n.regStepContact), null),
      3 => (t.text(l10n.regStepIdentity), t.text(l10n.regDocumentHelp)),
      4 => (t.text(l10n.regStepCards), t.text(l10n.regCardsHelp)),
      5 => (t.text(l10n.regStepFace), t.text(l10n.regFaceIntro)),
      _ => (t.text(l10n.regStepReview), t.text(l10n.regReviewTitle)),
    };
    final isLast = _page == _totalSteps - 1;
    return RegPageShell(
      title: title,
      subtitle: subtitle,
      step: _page,
      totalSteps: _totalSteps,
      onBack: _page > 1 ? _back : null,
      footer: RegButtons(
        backLabel: _page > 1 ? t.text(l10n.regBack) : null,
        onBack: _page > 1 ? _back : null,
        nextLabel: _page == 0
            ? t.text(l10n.regStartButton)
            : isLast
            ? t.text(l10n.regSubmit)
            : t.text(l10n.regNext),
        onNext: _busy ? null : _next,
        busy: isLast && _busy,
      ),
      child: Column(
        children: [
          ..._buildPage(t, l10n),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: const TextStyle(color: regDanger, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildPage(AppTextController t, AppLocalizations l10n) {
    switch (_page) {
      case 0:
        return [_welcomePage(t, l10n)];
      case 1:
        return [_personalPage(t, l10n)];
      case 2:
        return [_contactPage(t, l10n)];
      case 3:
        return [_identityPage(t, l10n)];
      case 4:
        return [_cardsPage(t, l10n)];
      case 5:
        return [_facePage(t, l10n)];
      default:
        return [_reviewPage(t, l10n)];
    }
  }

  Widget _welcomePage(AppTextController t, AppLocalizations l10n) {
    return RegCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [regBlue, regTeal]),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.text(l10n.regWelcomeTitle),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: regTextDark,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            t.text(l10n.regWelcomeBody),
            style: const TextStyle(
              fontSize: 14,
              color: regTextMuted,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _personalPage(AppTextController t, AppLocalizations l10n) {
    final country = _countryIso2 == null
        ? null
        : widget.controller.catalog.country(_countryIso2!);
    final countryName = country == null
        ? t.text(l10n.regSelectCountry)
        : '${country.flagOrCode}  ${country.nameFor(t.language)}';
    return Column(
      children: [
        RegCard(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _pickCountry,
            child: Row(
              children: [
                const Icon(Icons.public_rounded, color: regBlue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.text(l10n.regCountryLabel),
                        style: const TextStyle(
                          fontSize: 11,
                          color: regTextMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        countryName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: regTextDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: regTextMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        RegCard(
          child: Column(
            children: [
              TextField(
                controller: _first,
                textInputAction: TextInputAction.next,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regFirstName),
                  icon: Icons.person_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _last,
                textInputAction: TextInputAction.next,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regLastName),
                  icon: Icons.badge_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _father,
                textInputAction: TextInputAction.next,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regFatherName),
                  icon: Icons.family_restroom_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _birth,
                readOnly: true,
                onTap: _pickBirthDate,
                textDirection: TextDirection.ltr,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regBirthDate),
                  hint: t.text(l10n.regSelectDate),
                  icon: Icons.cake_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _education,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regEducation),
                  icon: Icons.school_rounded,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  t.text(l10n.regEmployment),
                  style: const TextStyle(
                    fontSize: 12,
                    color: regTextMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    [
                          (t.text(l10n.regEmploymentEmployed), 'employed'),
                          (t.text(l10n.regEmploymentStudent), 'student'),
                          (t.text(l10n.regEmploymentUnemployed), 'unemployed'),
                          (t.text(l10n.regEmploymentOther), 'other'),
                        ]
                        .map(
                          (e) => ChoiceChip(
                            label: Text(e.$1),
                            selected: _employmentStatus == e.$2,
                            onSelected: (selected) => setState(() {
                              _employmentStatus = selected ? e.$2 : '';
                            }),
                          ),
                        )
                        .toList(),
              ),
              if (_employmentStatus == 'employed') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _job,
                  decoration: regInputDecoration(
                    context,
                    label: t.text(l10n.regJob),
                    icon: Icons.engineering_rounded,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _requestedJob,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regRequestedJob),
                  icon: Icons.apps_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _problem,
                maxLines: 3,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regProblemReport),
                  icon: Icons.report_problem_outlined,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _contactPage(AppTextController t, AppLocalizations l10n) {
    return Column(
      children: [
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.text(l10n.regPhone),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: regTextDark,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _phones.length; i++) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 88,
                      child: TextField(
                        controller: _phoneCodes[i],
                        textDirection: TextDirection.ltr,
                        keyboardType: TextInputType.phone,
                        decoration: regInputDecoration(context, label: 'Code'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _phones[i],
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        decoration: regInputDecoration(
                          context,
                          label: t.text(l10n.regPhoneHint),
                          icon: Icons.phone_rounded,
                        ),
                      ),
                    ),
                    if (_phones.length > 1)
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _phones.removeAt(i).dispose();
                            _phoneCodes.removeAt(i).dispose();
                          });
                        },
                        tooltip: t.text(l10n.regRemove),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: regDanger,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (_phones.length < maxPhoneNumbers)
                TextButton.icon(
                  onPressed: () => setState(_addPhoneField),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(t.text(l10n.regAddPhone)),
                )
              else
                Text(
                  t.text(l10n.regPhoneMax),
                  style: const TextStyle(fontSize: 12, color: regWarning),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        RegCard(
          child: Column(
            children: [
              TextField(
                controller: _postal,
                textDirection: TextDirection.ltr,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regPostalCode),
                  icon: Icons.markunread_mailbox_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _homeAddress,
                maxLines: 2,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regHomeAddress),
                  icon: Icons.home_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _workAddress,
                maxLines: 2,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regWorkAddress),
                  icon: Icons.business_rounded,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _identityPage(AppTextController t, AppLocalizations l10n) {
    final hasImage =
        _docImagePath.isNotEmpty && File(_docImagePath).existsSync();
    return Column(
      children: [
        RegCard(
          child: Column(
            children: [
              TextField(
                controller: _docType,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regDocumentType),
                  icon: Icons.credit_card_rounded,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _docNumber,
                textDirection: TextDirection.ltr,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regDocumentNumber),
                  icon: Icons.numbers_rounded,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(_docImagePath),
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 180,
                      color: regBg,
                      child: const Icon(
                        Icons.broken_image_rounded,
                        color: regTextMuted,
                        size: 44,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _docImagePath = '';
                      _faceResult = null;
                    });
                    _saveDraft();
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(t.text(l10n.regRemove)),
                ),
              ] else
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  decoration: BoxDecoration(
                    color: regBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: regBorder),
                  ),
                  child: const Icon(
                    Icons.add_photo_alternate_rounded,
                    color: regBlue,
                    size: 46,
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _pickDocumentImage,
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(t.text(l10n.regPickImage)),
              ),
              if (hasImage) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _runDocumentOcr,
                  icon: const Icon(Icons.document_scanner_rounded),
                  label: Text(t.text(l10n.regDocumentOcr)),
                ),
                if (_docOcrResult != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _docOcrResult!.rawText,
                    style: const TextStyle(fontSize: 12, color: regTextMuted),
                  ),
                  if (_docOcrMismatches.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _docOcrMismatches
                            .map((m) => m.name)
                            .join(', '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _cardsPage(AppTextController t, AppLocalizations l10n) {
    final full = _cards.length >= maxSavedCards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_cards.isNotEmpty)
          RegCard(
            child: Column(
              children: [
                for (final card in _cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.credit_card_rounded, color: regBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            formatCardForDisplay(card),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                              color: regTextDark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _cards = [
                                for (final c in _cards)
                                  if (c != card) c,
                              ];
                            });
                            _saveDraft();
                          },
                          tooltip: t.text(l10n.regRemove),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: regDanger,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (_cards.isNotEmpty) const SizedBox(height: 12),
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (full)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    t.text(l10n.regCardLimit),
                    style: const TextStyle(fontSize: 12, color: regWarning),
                  ),
                ),
              FilledButton.icon(
                onPressed: (_busy || full) ? null : _scanCardCamera,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.document_scanner_rounded),
                label: Text(t.text(l10n.regCardScanCamera)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: (_busy || full) ? null : _scanCardQr,
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: Text(t.text(l10n.regCardScanQr)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: (_busy || full) ? null : _scanCardGallery,
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(t.text(l10n.regCardScanGallery)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: (_busy || full) ? null : _addCardManual,
                icon: const Icon(Icons.keyboard_rounded),
                label: Text(t.text(l10n.regAddCard)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        RegCheckTile(
          value: _cardsConsent,
          onChanged: (v) => setState(() => _cardsConsent = v),
          title: t.text(l10n.regCardConsent),
        ),
      ],
    );
  }

  Widget _facePage(AppTextController t, AppLocalizations l10n) {
    final face = _faceResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.face_retouching_natural_rounded,
                color: regBlue,
                size: 42,
              ),
              const SizedBox(height: 10),
              Text(
                t.text(l10n.regFaceIntro),
                style: const TextStyle(
                  fontSize: 13,
                  color: regTextMuted,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 10),
              RegCheckTile(
                value: _biometricConsent,
                onChanged: (v) => setState(() => _biometricConsent = v),
                title: t.text(l10n.regFaceConsent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (face != null)
          RegCard(
            child: Row(
              children: [
                Icon(
                  face.matched
                      ? Icons.verified_rounded
                      : face.outcome == FaceMatchOutcome.review
                      ? Icons.fact_check_rounded
                      : Icons.gpp_bad_rounded,
                  color: face.matched
                      ? regSuccess
                      : face.outcome == FaceMatchOutcome.review
                      ? regWarning
                      : regDanger,
                  size: 34,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.text(
                      face.matched ? l10n.regFacePassed : l10n.regFaceFailed,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: face.matched ? regSuccess : regDanger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (face != null) const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _runFaceStep,
          icon: const Icon(Icons.face_rounded),
          label: Text(
            t.text(face == null ? l10n.regStartFace : l10n.regFaceRetry),
          ),
        ),
      ],
    );
  }

  Widget _reviewPage(AppTextController t, AppLocalizations l10n) {
    final country = _countryIso2 == null
        ? '-'
        : widget.controller.catalog
                  .country(_countryIso2!)
                  ?.nameFor(t.language) ??
              _countryIso2!;
    final phones = [
      for (var i = 0; i < _phones.length; i++)
        if (rawPhoneDigits(_phones[i].text).isNotEmpty)
          '${_phoneCodes[i].text.trim()} ${rawPhoneDigits(_phones[i].text)}',
    ].join('، ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegCard(
          child: Column(
            children: [
              _reviewRow(t.text(l10n.regReviewCountry), country),
              _reviewRow(
                t.text(l10n.regReviewName),
                '${_first.text.trim()} ${_last.text.trim()}'.trim(),
              ),
              _reviewRow(
                t.text(l10n.regReviewPhone),
                phones.isEmpty ? '-' : phones,
              ),
              _reviewRow(
                t.text(l10n.regReviewCards),
                _cards.isEmpty
                    ? '-'
                    : _cards.map(formatCardForDisplay).join('\n'),
                ltr: true,
              ),
              _reviewRow(
                t.text(l10n.regReviewFace),
                t.text(
                  _faceResult?.matched == true
                      ? l10n.regFacePassed
                      : l10n.regFaceFailed,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.text(l10n.regReviewSecret),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: regTextDark,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _secret,
                obscureText: true,
                decoration: regInputDecoration(
                  context,
                  label: t.text(l10n.regSecretLabel),
                  icon: Icons.lock_rounded,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        RegCheckTile(
          value: _finalConsent,
          onChanged: (v) => setState(() => _finalConsent = v),
          title: t.text(l10n.regConsentFinal),
        ),
      ],
    );
  }

  Widget _reviewRow(String label, String value, {bool ltr = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: regTextMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textDirection: ltr ? TextDirection.ltr : null,
              style: const TextStyle(
                fontSize: 14,
                color: regTextDark,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
