import 'dart:io';

import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

/// Result of running OCR on an identity document image.
class DocumentOcrResult {
  const DocumentOcrResult({
    required this.rawText,
    this.firstName,
    this.lastName,
    this.dateOfBirth,
    this.documentNumber,
  });

  final String rawText;
  final String? firstName;
  final String? lastName;
  final String? dateOfBirth;
  final String? documentNumber;

  bool get hasAnyField =>
      (firstName != null && firstName!.trim().isNotEmpty) ||
      (lastName != null && lastName!.trim().isNotEmpty) ||
      (dateOfBirth != null && dateOfBirth!.trim().isNotEmpty) ||
      (documentNumber != null && documentNumber!.trim().isNotEmpty);
}

/// Field-level mismatches between OCR output and form values.
enum DocumentFieldMismatch { firstName, lastName, dateOfBirth, documentNumber }

class DocumentOcrService {
  const DocumentOcrService();

  /// Parses raw OCR text. Exposed for testing.
  DocumentOcrResult parseText(String raw) => _parse(raw);

  /// Runs Tesseract on [imagePath]. [language] is a Tesseract language code
  /// (e.g. 'eng', 'fas', 'eng+fas').
  Future<DocumentOcrResult> recognize(
    String imagePath, {
    String language = 'eng+fas',
  }) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw StateError('document image not found: $imagePath');
    }
    final raw = await TesseractOcr.extractText(
      imagePath,
      config: OCRConfig(language: language),
    );
    return _parse(raw);
  }

  /// Best-effort extraction of name, date of birth and document number from
  /// raw OCR text. Handles Latin and Persian/Arabic digits.
  DocumentOcrResult _parse(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? firstName;
    String? lastName;
    String? dob;
    String? docNumber;

    // Label-based extraction first.
    for (final line in lines) {
      final normalized = _normalizeDigits(line);
      final lower = normalized.toLowerCase();
      final isLastNameLine = _containsAny(lower, const [
        'last name',
        'surname',
        'family',
        'نام خانوادگی',
        'فامیلی',
      ]);
      if (!isLastNameLine &&
          _containsAny(lower, const ['first name', 'given name', 'نام'])) {
        final value = _valueAfterLabel(
          normalized,
          const ['first name', 'given name', 'نام'],
        );
        if (value != null && value.isNotEmpty && !_looksLikeDate(value)) {
          final parts = value.split(RegExp(r'\s+'));
          if (parts.length >= 2 && firstName == null && lastName == null) {
            firstName = parts.first;
            lastName = parts.sublist(1).join(' ');
          } else {
            firstName ??= value;
          }
        }
      }
      if (_containsAny(lower, const ['last name', 'surname', 'family', 'نام خانوادگی', 'فامیلی'])) {
        final value = _valueAfterLabel(
          normalized,
          const ['last name', 'surname', 'family', 'نام خانوادگی', 'فامیلی'],
        );
        if (value != null && value.isNotEmpty) {
          lastName = value;
        }
      }
      if (_containsAny(lower, const ['date of birth', 'birth date', 'dob', 'تاریخ تولد', 'تولد'])) {
        final value = _valueAfterLabel(
          normalized,
          const ['date of birth', 'birth date', 'dob', 'تاریخ تولد', 'تولد'],
        );
        final date = value != null ? _findDate(value) : null;
        if (date != null) dob = date;
      }
      if (_containsAny(lower, const ['document number', 'id number', 'شماره', 'شماره ملی', 'کد ملی'])) {
        final value = _valueAfterLabel(
          normalized,
          const ['document number', 'id number', 'شماره', 'شماره ملی', 'کد ملی'],
        );
        final digits = _extractDigits(value ?? normalized);
        if (digits.length >= 6) docNumber = digits;
      }
    }

    // Date fallback: first date-like token in the whole text.
    if (dob == null) {
      for (final line in lines) {
        final d = _findDate(_normalizeDigits(line));
        if (d != null) {
          dob = d;
          break;
        }
      }
    }

    // Name fallback: first non-date, non-numeric, non-label line.
    if (firstName == null && lastName == null) {
      for (final line in lines) {
        final normalized = _normalizeDigits(line);
        if (_findDate(normalized) != null) continue;
        if (RegExp(r'^[\d\s\-/]+$').hasMatch(normalized)) continue;
        if (normalized.length < 3) continue;
        final lower = normalized.toLowerCase();
        if (_containsAny(lower, const ['date', 'birth', 'number', 'شماره', 'تاریخ'])) {
          continue;
        }
        final parts = normalized.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          firstName = parts.first;
          lastName = parts.sublist(1).join(' ');
        } else {
          firstName = normalized;
        }
        break;
      }
    }

    // Document number fallback: longest digit run with at least 6 digits.
    if (docNumber == null) {
      var best = '';
      for (final line in lines) {
        final digits = _extractDigits(_normalizeDigits(line));
        if (digits.length > best.length && digits.length >= 6) {
          best = digits;
        }
      }
      if (best.isNotEmpty) docNumber = best;
    }

    return DocumentOcrResult(
      rawText: raw,
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: dob,
      documentNumber: docNumber,
    );
  }

  String _normalizeDigits(String s) {
    const map = <String, String>{
      '۰': '0',
      '۱': '1',
      '۲': '2',
      '۳': '3',
      '۴': '4',
      '۵': '5',
      '۶': '6',
      '۷': '7',
      '۸': '8',
      '۹': '9',
      '٠': '0',
      '١': '1',
      '٢': '2',
      '٣': '3',
      '٤': '4',
      '٥': '5',
      '٦': '6',
      '٧': '7',
      '٨': '8',
      '٩': '9',
    };
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      buf.write(map[ch] ?? ch);
    }
    return buf.toString();
  }

  bool _containsAny(String haystack, List<String> needles) {
    for (final n in needles) {
      if (haystack.contains(n)) return true;
    }
    return false;
  }

  String? _valueAfterLabel(String line, List<String> labels) {
    final lower = line.toLowerCase();
    for (final label in labels) {
      final i = lower.indexOf(label);
      if (i >= 0) {
        var rest = line.substring(i + label.length);
        rest = rest.replaceFirst(RegExp(r'^[\s:：\-–]+'), '');
        if (rest.trim().isNotEmpty) return rest.trim();
      }
    }
    final idx = line.indexOf(':');
    if (idx >= 0 && idx + 1 < line.length) {
      return line.substring(idx + 1).trim();
    }
    final parts = line.split(RegExp(r'[:\-–]'));
    if (parts.length >= 2) {
      final rest = parts.sublist(1).join(':').trim();
      if (rest.isNotEmpty) return rest;
    }
    return null;
  }

  String? _findDate(String text) {
    final dateRegex = RegExp(
      r'\b(\d{4}[-/]\d{1,2}[-/]\d{1,2}|\d{1,2}[-/]\d{1,2}[-/]\d{2,4})\b',
    );
    final m = dateRegex.firstMatch(text);
    if (m == null) return null;
    return _normalizeDate(m.group(0)!);
  }

  bool _looksLikeDate(String value) => _findDate(value) != null;

  String _normalizeDate(String raw) {
    final cleaned = raw.replaceAll('/', '-');
    final dmy = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$').firstMatch(cleaned);
    if (dmy != null) {
      final d = dmy.group(1)!.padLeft(2, '0');
      final m = dmy.group(2)!.padLeft(2, '0');
      final y = dmy.group(3)!;
      return '$y-$m-$d';
    }
    return cleaned;
  }

  String _extractDigits(String s) =>
      s.replaceAll(RegExp(r'[^0-9]'), '');

  /// Compares OCR result with form values. Returns list of mismatched fields.
  List<DocumentFieldMismatch> compare(
    DocumentOcrResult ocr, {
    required String formFirstName,
    required String formLastName,
    required String formDateOfBirth,
    String? formDocumentNumber,
  }) {
    final mismatches = <DocumentFieldMismatch>[];
    if (ocr.firstName != null &&
        ocr.firstName!.trim().isNotEmpty &&
        !_namesEqual(ocr.firstName!, formFirstName)) {
      mismatches.add(DocumentFieldMismatch.firstName);
    }
    if (ocr.lastName != null &&
        ocr.lastName!.trim().isNotEmpty &&
        !_namesEqual(ocr.lastName!, formLastName)) {
      mismatches.add(DocumentFieldMismatch.lastName);
    }
    if (ocr.dateOfBirth != null &&
        ocr.dateOfBirth!.trim().isNotEmpty &&
        formDateOfBirth.trim().isNotEmpty &&
        !_datesEqual(ocr.dateOfBirth!, formDateOfBirth)) {
      mismatches.add(DocumentFieldMismatch.dateOfBirth);
    }
    if (ocr.documentNumber != null &&
        ocr.documentNumber!.trim().isNotEmpty &&
        formDocumentNumber != null &&
        formDocumentNumber.trim().isNotEmpty &&
        ocr.documentNumber != formDocumentNumber.trim()) {
      mismatches.add(DocumentFieldMismatch.documentNumber);
    }
    return mismatches;
  }

  bool _namesEqual(String a, String b) {
    return _normalizeName(a) == _normalizeName(b);
  }

  String _normalizeName(String s) {
    return _normalizeDigits(s)
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _datesEqual(String a, String b) {
    return _normalizeDate(a) == _normalizeDate(b);
  }
}
