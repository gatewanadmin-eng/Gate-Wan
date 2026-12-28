import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/registration/card_number.dart';

void main() {
  group('card number formatting and validation', () {
    test('normalizes Persian and Arabic digits', () {
      expect(normalizeDigits('۶۰۳۷ ۹۹۷۵'), '6037 9975');
      expect(normalizeDigits('١٢٣٤'), '1234');
      expect(normalizeDigits('12ab34'), '12ab34');
    });

    test('formats from eight digits with dashes', () {
      expect(formatCardForDisplay('6037997512345678'), '6037-9975-1234-5678');
      expect(formatCardForDisplay('60379975'), '6037-9975');
    });

    test('formats short values with spaces', () {
      expect(formatCardForDisplay('1234567'), '1234 567');
    });

    test('stores raw digits without separators', () {
      expect(rawCardDigits('6037-9975 1234-5678'), '6037997512345678');
      expect(rawCardDigits('۶۰۳۷-۹۹۷۵'), '60379975');
    });

    test('Luhn accepts valid and rejects invalid numbers', () {
      expect(isValidLuhn('6037997512345678'), isFalse);
      expect(isValidLuhn('4532015112830366'), isTrue);
      expect(isValidLuhn('4532015112830367'), isFalse);
      expect(isPlausibleCardNumber('4532015112830366'), isTrue);
      expect(isPlausibleCardNumber('4532'), isFalse);
      expect(hasPlausibleIin('0532015112830366'), isFalse);
    });

    test('extracts digit candidates from OCR text with other fields', () {
      final text =
          'Bank Melli\nCard 6104-3378-1234-5678\n'
          'Exp 12/29\nشماره ۶۰۳۷ ۹۹۷۵ ۱۲۳۴ ۵۶۷۸\nCVV 123';
      final candidates = extractCardCandidates(text);
      final raws = candidates.map((c) => c.raw).toList();
      expect(raws, contains('6104337812345678'));
      expect(raws, contains('6037997512345678'));
      // Expiry and CVV are too short to be card numbers.
      expect(raws, isNot(contains('1229')));
      expect(raws, isNot(contains('123')));
      final verified = candidates.firstWhere(
        (c) => c.raw == '6104337812345678',
      );
      expect(verified.source, CardCandidateSource.ocr);
      expect(verified.lengthValid, isTrue);
    });

    test('accepts known QR payloads only', () {
      final plain = parseCardQrPayload('6104 3378 1234 5678');
      expect(plain, hasLength(1));
      expect(plain.first.raw, '6104337812345678');
      expect(plain.first.source, CardCandidateSource.qr);

      final prefixed = parseCardQrPayload('PAN=6104337812345678');
      expect(prefixed, hasLength(1));

      expect(parseCardQrPayload('https://example.com/pay?id=123'), isEmpty);
      expect(parseCardQrPayload('hello world'), isEmpty);
      expect(parseCardQrPayload('6104'), isEmpty);
    });
  });
}
