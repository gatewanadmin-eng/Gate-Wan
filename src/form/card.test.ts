import { describe, expect, it } from 'vitest';
import {
  caretAfterDigits,
  countDigitsBefore,
  extractCardCandidates,
  extractCardFromQr,
  formatCardDigits,
  formatCardInput,
  maskCardDigits,
  normalizeCardDigits,
  passesLuhn,
} from './card';
import { EMPTY_PAGE6, validatePage6 } from './validation';

describe('bank card digits', () => {
  it('converts Persian and Arabic digits to Latin and drops other characters', () => {
    expect(normalizeCardDigits('۶۰۳۷-۹۹۹۹ ۱۲۳۴ abc')).toBe('603799991234');
    expect(normalizeCardDigits('٦٠٣٧ ٩٩٩٩')).toBe('60379999');
  });

  it('does not exceed 19 digits', () => {
    expect(normalizeCardDigits('1'.repeat(30))).toHaveLength(19);
  });

  it('groups 16 digits as 4-4-4-4', () => {
    expect(formatCardDigits('6037999912345678')).toBe('6037 9999 1234 5678');
  });

  it('groups 15 digits as 4-6-5', () => {
    expect(formatCardDigits('123456789012345')).toBe('1234 567890 12345');
  });

  it('groups 19 digits in blocks of 4', () => {
    expect(formatCardDigits('1'.repeat(19))).toBe('1111 1111 1111 1111 111');
  });
});

describe('bank card caret', () => {
  it('keeps caret after the same digit when inserting', () => {
    const result = formatCardInput('6037', 4);
    expect(result.formatted).toBe('6037');
    expect(caretAfterDigits('6037 9999', result.caretDigitCount)).toBe(4);
    expect(result.caretDigitCount).toBe(4);
  });

  it('counts digits before caret when deleting a separator', () => {
    expect(countDigitsBefore('6037 9999', 5)).toBe(4);
    const result = formatCardInput('6037 999', 5);
    expect(result.formatted).toBe('6037 999');
    expect(result.caretDigitCount).toBe(4);
  });
});

describe('bank card Luhn and masking', () => {
  it('checks Luhn for valid and invalid numbers', () => {
    expect(passesLuhn('4532015112830366')).toBe(true);
    expect(passesLuhn('4532015112830367')).toBe(false);
  });

  it('shows only the last 4 digits', () => {
    expect(maskCardDigits('6037999912345678')).toBe('•••• •••• •••• 5678');
    expect(maskCardDigits('123456789012345')).toBe('•••• •••••• •2345');
  });
});

describe('bank card from QR and OCR text', () => {
  it('extracts a card number from a QR payload', () => {
    expect(extractCardFromQr('6037999912345678')).toBe('6037999912345678');
    expect(extractCardFromQr('card=6037-9999-1234-5678')).toBe('6037999912345678');
    expect(extractCardFromQr('hello')).toBeNull();
  });

  it('finds card candidates in OCR text', () => {
    const text = 'Bank Card\n6037 9999 1234 5678\nExp 12/29';
    expect(extractCardCandidates(text)).toEqual(['6037999912345678']);
  });
});

describe('page 6 validation', () => {
  it('empty card is valid because the field is optional', () => {
    expect(validatePage6(EMPTY_PAGE6)).toEqual([]);
  });

  it('accepts digits up to 19', () => {
    expect(validatePage6({ cardNumber: '6037999912345678' })).toEqual([]);
    expect(validatePage6({ cardNumber: '1'.repeat(19) })).toEqual([]);
    expect(validatePage6({ cardNumber: '1'.repeat(20) })).toEqual(['cardNumber']);
    expect(validatePage6({ cardNumber: '6037-9999' })).toEqual(['cardNumber']);
  });
});
