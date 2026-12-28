/// Bank card number helpers (section 11 of the phase 1 prompt).
///
/// The prompt makes no claim that every card format in the world is known.
/// The app reads all digit candidates, normalizes Persian/Arabic digits,
/// checks length and the Luhn check digit, and lets the user pick the right
/// number or correct it by hand. Stored values are always raw digits.
library;

/// Minimum and maximum supported card length (ISO/IEC 7812 range 8..19).
const int minCardDigits = 8;
const int maxCardDigits = 19;

/// Default limit for saved cards (section 11).
const int maxSavedCards = 10;

/// Converts Persian (۰-۹), Arabic-Indic (٠-٩) and Latin digits to ASCII digits.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Keeps only ASCII digits and limits the length to [maxDigits].
String rawCardDigits(String input, {int maxDigits = maxCardDigits}) {
  final normalized = normalizeDigits(input);
  final digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length > maxDigits ? digits.substring(0, maxDigits) : digits;
}

/// Luhn check digit test. An empty string is not valid.
bool isValidLuhn(String digits) {
  final raw = rawCardDigits(digits);
  if (raw.isEmpty) return false;
  var sum = 0;
  var doubleIt = false;
  for (var i = raw.length - 1; i >= 0; i--) {
    var value = raw.codeUnitAt(i) - 0x30;
    if (doubleIt) {
      value *= 2;
      if (value > 9) value -= 9;
    }
    sum += value;
    doubleIt = !doubleIt;
  }
  return sum % 10 == 0;
}

/// Length check only (8..19 digits).
bool hasValidCardLength(String digits) {
  final length = rawCardDigits(digits).length;
  return length >= minCardDigits && length <= maxCardDigits;
}

/// Basic ISO/IEC 7812 plausibility: the major industry digit is not zero.
bool hasPlausibleIin(String digits) {
  final raw = rawCardDigits(digits);
  if (raw.length < minCardDigits) return false;
  final first = raw.codeUnitAt(0) - 0x30;
  return first >= 1 && first <= 9;
}

/// True when the number passes length, IIN plausibility and Luhn.
bool isPlausibleCardNumber(String digits) =>
    hasValidCardLength(digits) &&
    hasPlausibleIin(digits) &&
    isValidLuhn(digits);

/// Display form only: groups of four with a dash when the number has at least
/// eight digits, and groups of four with a space when it is shorter.
/// The stored value never contains spaces or dashes.
String formatCardForDisplay(String input) {
  final digits = rawCardDigits(input);
  if (digits.isEmpty) return '';
  final separator = digits.length >= minCardDigits ? '-' : ' ';
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && i % 4 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

enum CardCandidateSource { ocr, qr }

/// One digit sequence found in OCR text or a QR payload.
class CardCandidate {
  const CardCandidate({required this.raw, required this.source});

  final String raw;
  final CardCandidateSource source;

  bool get lengthValid => hasValidCardLength(raw);
  bool get iinPlausible => hasPlausibleIin(raw);
  bool get luhnValid => isValidLuhn(raw);

  /// True only when every check passes. A candidate that fails a check can
  /// still be shown so the user can correct it by hand.
  bool get plausible => isPlausibleCardNumber(raw);

  String get display => formatCardForDisplay(raw);
}

final RegExp _candidatePattern = RegExp(r'[0-9](?:[ \t\-.]?[0-9]){4,24}');

/// Finds all digit candidates in normalized text. OCR text may contain other
/// card fields; the user chooses the card number from this list.
List<CardCandidate> extractCardCandidates(
  String text, {
  CardCandidateSource source = CardCandidateSource.ocr,
}) {
  final normalized = normalizeDigits(text);
  final seen = <String>{};
  final result = <CardCandidate>[];
  for (final match in _candidatePattern.allMatches(normalized)) {
    final raw = match.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.length < 6 || raw.length > maxCardDigits) continue;
    if (!seen.add(raw)) continue;
    result.add(CardCandidate(raw: raw, source: source));
  }
  // Also accept long continuous runs longer than maxCardDigits? No: a card
  // number is 8..19 digits. Runs of 20+ digits are not card numbers.
  return result;
}

/// Known QR payload formats for card numbers. Unknown payloads are rejected:
/// the presence of a QR code alone does not prove a valid card number.
List<CardCandidate> parseCardQrPayload(String payload) {
  var text = payload.trim();
  if (text.isEmpty) return const [];
  final prefix = RegExp(r'^(?:card|pan)\s*[:=]\s*', caseSensitive: false);
  text = text.replaceFirst(prefix, '');
  // Only digits, spaces, tabs, dots and dashes are valid in a known payload.
  if (!RegExp(r'^[0-9\u0660-\u0669\u06F0-\u06F9 \t.\-]+$').hasMatch(text)) {
    return const [];
  }
  final raw = rawCardDigits(text);
  if (raw.length < minCardDigits || raw.length > maxCardDigits) return const [];
  // A known payload must contain exactly one number.
  final candidates = extractCardCandidates(
    text,
    source: CardCandidateSource.qr,
  );
  if (candidates.length != 1) return const [];
  return candidates;
}
