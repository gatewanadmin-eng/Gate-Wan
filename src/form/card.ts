export const MIN_CARD_DIGITS = 1;
export const MAX_CARD_DIGITS = 19;

const PERSIAN_DIGITS = '۰۱۲۳۴۵۶۷۸۹';
const ARABIC_DIGITS = '٠١٢٣٤٥٦٧٨٩';

/** Convert Persian/Arabic-Indic digits to Latin and drop any other non-digit. */
export function normalizeCardDigits(value: string): string {
  let out = '';
  for (const ch of value) {
    const p = PERSIAN_DIGITS.indexOf(ch);
    if (p >= 0) {
      out += String(p);
      continue;
    }
    const a = ARABIC_DIGITS.indexOf(ch);
    if (a >= 0) {
      out += String(a);
      continue;
    }
    if (ch >= '0' && ch <= '9') out += ch;
  }
  return out.slice(0, MAX_CARD_DIGITS);
}

/**
 * Group digits for display:
 * - 15 digits: 4-6-5 (e.g. 1234 567890 12345)
 * - otherwise: groups of 4 (4-4-4-4, longer cards continue in 4s)
 */
export function formatCardDigits(digits: string): string {
  const d = normalizeCardDigits(digits);
  if (d.length === 0) return '';
  const groups: number[] = d.length === 15 ? [4, 6, 5] : [4, 4, 4, 4, 4];
  const parts: string[] = [];
  let pos = 0;
  for (const size of groups) {
    if (pos >= d.length) break;
    parts.push(d.slice(pos, pos + size));
    pos += size;
  }
  if (pos < d.length) parts.push(d.slice(pos));
  return parts.join(' ');
}

/** Number of digits that appear before the caret in a formatted string. */
export function countDigitsBefore(formatted: string, caret: number): number {
  let n = 0;
  for (let i = 0; i < caret && i < formatted.length; i += 1) {
    const ch = formatted.charAt(i);
    if (ch >= '0' && ch <= '9') n += 1;
  }
  return n;
}

/** Caret position in a formatted string after `digitCount` digits. */
export function caretAfterDigits(formatted: string, digitCount: number): number {
  if (digitCount <= 0) return 0;
  let seen = 0;
  for (let i = 0; i < formatted.length; i += 1) {
    const ch = formatted.charAt(i);
    if (ch >= '0' && ch <= '9') {
      seen += 1;
      if (seen === digitCount) return i + 1;
    }
  }
  return formatted.length;
}

export interface FormattedResult {
  digits: string;
  formatted: string;
  caretDigitCount: number;
}

/** Format an input value and remember where the caret should stay. */
export function formatCardInput(raw: string, caret: number): FormattedResult {
  const digitsBefore = countDigitsBefore(raw, caret);
  const digits = normalizeCardDigits(raw);
  const formatted = formatCardDigits(digits);
  // If the raw value had separators, count digits before caret directly.
  let digitCount = digitsBefore;
  if (digitCount > digits.length) digitCount = digits.length;
  return {
    digits,
    formatted,
    caretDigitCount: digitCount,
  };
}

/** Luhn check. Cards that do not use Luhn simply report false; callers show a note only. */
export function passesLuhn(digits: string): boolean {
  const d = normalizeCardDigits(digits);
  if (d.length === 0) return false;
  let sum = 0;
  let double = false;
  for (let i = d.length - 1; i >= 0; i -= 1) {
    let n = d.charCodeAt(i) - 48;
    if (double) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    double = !double;
  }
  return sum % 10 === 0;
}

/** Mask a card number so only the last 4 digits remain visible. */
export function maskCardDigits(digits: string): string {
  const d = normalizeCardDigits(digits);
  if (d.length === 0) return '';
  const last = d.slice(-4);
  const hiddenCount = Math.max(0, d.length - 4);
  // Keep the same grouping as the full number.
  const masked = '•'.repeat(hiddenCount) + last;
  return formatCardDigitsTail(masked, d.length);
}

function formatCardDigitsTail(masked: string, originalLength: number): string {
  const groups: number[] = originalLength === 15 ? [4, 6, 5] : [4, 4, 4, 4, 4];
  const parts: string[] = [];
  let pos = 0;
  for (const size of groups) {
    if (pos >= masked.length) break;
    parts.push(masked.slice(pos, pos + size));
    pos += size;
  }
  if (pos < masked.length) parts.push(masked.slice(pos));
  return parts.join(' ');
}

/**
 * Extract candidate card numbers (12..19 digits) from OCR text.
 * Returns unique digit strings in order of appearance.
 */
export function extractCardCandidates(text: string): string[] {
  const normalized = text
    .split('')
    .map((ch) => {
      const p = PERSIAN_DIGITS.indexOf(ch);
      if (p >= 0) return String(p);
      const a = ARABIC_DIGITS.indexOf(ch);
      if (a >= 0) return String(a);
      return ch;
    })
    .join('');
  const found: string[] = [];
  const seen = new Set<string>();
  const re = /[0-9][0-9\s\-.]{9,30}[0-9]/g;
  for (const match of normalized.matchAll(re)) {
    const digits = normalizeCardDigits(match[0]);
    if (digits.length >= 12 && digits.length <= MAX_CARD_DIGITS && !seen.has(digits)) {
      seen.add(digits);
      found.push(digits);
    }
  }
  return found;
}

/**
 * Parse a scanned QR payload. Accepts plain digits or a payload containing a
 * 12..19 digit run (e.g. "card=6037...").
 */
export function extractCardFromQr(payload: string): string | null {
  const candidates = extractCardCandidates(payload);
  if (candidates.length > 0) return candidates[0]!;
  const digits = normalizeCardDigits(payload);
  if (digits.length >= 12 && digits.length <= MAX_CARD_DIGITS) return digits;
  return null;
}
