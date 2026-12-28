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
  });

  final String rawText;
  final String? firstName;
  final String? lastName;
  final String? dateOfBirth;

  bool get hasAnyField =>
      (firstName != null && firstName!.trim().isNotEmpty) ||
      (lastName != null && lastName!.trim().isNotEmpty) ||
      (dateOfBirth != null && dateOfBirth!.trim().isNotEmpty);
}

/// Field-level mismatches between OCR output and form values.
enum DocumentFieldMismatch { firstName, lastName, dateOfBirth }

class DocumentOcrService {
  const DocumentOcrService();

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

  /// Best-effort extraction of name and date of birth from raw OCR text.
  /// Parsing is heuristic: real accuracy depends on document type and layout.
  DocumentOcrResult _parse(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? firstName;
    String? lastName;
    String? dob;

    // Date of birth: look for a date-like token (YYYY-MM-DD, DD/MM/YYYY, etc.).
    final dateRegex = RegExp(
      r'\b(\d{4}[-/]\d{1,2}[-/]\d{1,2}|\d{1,2}[-/]\d{1,2}[-/]\d{2,4})\b',
    );
    for (final line in lines) {
      final m = dateRegex.firstMatch(line);
      if (m != null) {
        dob = _normalizeDate(m.group(0)!);
        break;
      }
    }

    // Name: take the first non-date, non-numeric line as a candidate full name.
    // Split into first/last by whitespace (best-effort).
    for (final line in lines) {
      if (dateRegex.hasMatch(line)) continue;
      if (RegExp(r'^\d+$').hasMatch(line.replaceAll(' ', ''))) continue;
      if (line.length < 3) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        firstName = parts.first;
        lastName = parts.sublist(1).join(' ');
      } else {
        firstName = line;
      }
      break;
    }

    return DocumentOcrResult(
      rawText: raw,
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: dob,
    );
  }

  String _normalizeDate(String raw) {
    // Convert common separators to ISO-ish when possible; otherwise return raw.
    final cleaned = raw.replaceAll('/', '-');
    // If DD-MM-YYYY, reorder to YYYY-MM-DD.
    final dmy = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$').firstMatch(cleaned);
    if (dmy != null) {
      final d = dmy.group(1)!.padLeft(2, '0');
      final m = dmy.group(2)!.padLeft(2, '0');
      final y = dmy.group(3)!;
      return '$y-$m-$d';
    }
    return cleaned;
  }

  /// Compares OCR result with form values. Returns list of mismatched fields.
  List<DocumentFieldMismatch> compare(
    DocumentOcrResult ocr, {
    required String formFirstName,
    required String formLastName,
    required String formDateOfBirth,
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
    return mismatches;
  }

  bool _namesEqual(String a, String b) {
    return _normalizeName(a) == _normalizeName(b);
  }

  String _normalizeName(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _datesEqual(String a, String b) {
    return _normalizeDate(a) == _normalizeDate(b);
  }
}
