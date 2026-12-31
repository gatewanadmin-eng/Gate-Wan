export type IsoDate = string;

const PERSIAN_DIGITS = '۰۱۲۳۴۵۶۷۸۹';
const ARABIC_DIGITS = '٠١٢٣٤٥٦٧٨٩';

export function normalizeDigits(value: string): string {
  return value.replace(/[۰-۹٠-٩]/g, (char) => {
    const persianIndex = PERSIAN_DIGITS.indexOf(char);
    if (persianIndex >= 0) return String(persianIndex);
    const arabicIndex = ARABIC_DIGITS.indexOf(char);
    return arabicIndex >= 0 ? String(arabicIndex) : char;
  });
}

function pad2(value: number): string {
  return String(value).padStart(2, '0');
}

export function isValidGregorianIso(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const [yearText, monthText, dayText] = value.split('-');
  const year = Number(yearText);
  const month = Number(monthText);
  const day = Number(dayText);
  const date = new Date(Date.UTC(year, month - 1, day));
  return (
    date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day
  );
}

export function parseGregorianInput(value: string): string | null {
  const normalized = normalizeDigits(value).trim();
  if (!normalized) return null;

  let year: number | null = null;
  let month: number | null = null;
  let day: number | null = null;

  const isoMatch = normalized.match(/^(\d{4})[./-](\d{1,2})[./-](\d{1,2})$/);
  if (isoMatch) {
    year = Number(isoMatch[1]);
    month = Number(isoMatch[2]);
    day = Number(isoMatch[3]);
  } else {
    const localMatch = normalized.match(/^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$/);
    if (localMatch) {
      day = Number(localMatch[1]);
      month = Number(localMatch[2]);
      year = Number(localMatch[3]);
    }
  }

  if (year === null || month === null || day === null) return null;
  const iso = `${year}-${pad2(month)}-${pad2(day)}`;
  return isValidGregorianIso(iso) ? iso : null;
}

function persianParts(timestamp: number): { year: number; month: number; day: number } {
  const formatter = new Intl.DateTimeFormat('en-US-u-ca-persian', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    timeZone: 'UTC',
  });
  const parts = formatter.formatToParts(new Date(timestamp));
  const get = (type: string) => parts.find((part) => part.type === type)?.value ?? '';
  return {
    year: Number(get('year')),
    month: Number(get('month')),
    day: Number(get('day')),
  };
}

function comparePersian(
  left: { year: number; month: number; day: number },
  right: { year: number; month: number; day: number },
): number {
  if (left.year !== right.year) return left.year - right.year;
  if (left.month !== right.month) return left.month - right.month;
  return left.day - right.day;
}

export function gregorianToJalali(iso: string): string | null {
  if (!isValidGregorianIso(iso)) return null;
  const dateParts = iso.split('-').map(Number);
  const year = dateParts[0] ?? 0;
  const month = dateParts[1] ?? 1;
  const day = dateParts[2] ?? 1;
  const timestamp = Date.UTC(year, month - 1, day);
  const parts = persianParts(timestamp);
  return `${parts.year}/${pad2(parts.month)}/${pad2(parts.day)}`;
}

export function jalaliToGregorian(value: string): string | null {
  const normalized = normalizeDigits(value).trim();
  if (!normalized) return null;

  let year: number | null = null;
  let month: number | null = null;
  let day: number | null = null;

  const yearFirst = normalized.match(/^(\d{4})[./-](\d{1,2})[./-](\d{1,2})$/);
  if (yearFirst) {
    year = Number(yearFirst[1]);
    month = Number(yearFirst[2]);
    day = Number(yearFirst[3]);
  } else {
    const yearLast = normalized.match(/^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$/);
    if (yearLast) {
      day = Number(yearLast[1]);
      month = Number(yearLast[2]);
      year = Number(yearLast[3]);
    }
  }

  if (year === null || month === null || day === null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;

  const target = { year, month, day };
  const startDay = Math.floor(Date.UTC(1800, 0, 1) / 86400000);
  const endDay = Math.floor(Date.UTC(2100, 11, 31) / 86400000);
  let low = startDay;
  let high = endDay;

  while (low <= high) {
    const mid = Math.floor((low + high) / 2);
    const parts = persianParts(mid * 86400000);
    const comparison = comparePersian(parts, target);
    if (comparison < 0) {
      low = mid + 1;
    } else if (comparison > 0) {
      high = mid - 1;
    } else {
      const date = new Date(mid * 86400000);
      return date.toISOString().slice(0, 10);
    }
  }

  return null;
}

export function jalaliMonthName(year: number, month: number, locale: string): string {
  const iso = jalaliToGregorian(`${year}/${String(month).padStart(2, '0')}/01`);
  if (!iso) return String(month);
  const dateParts = iso.split('-').map(Number);
  const y = dateParts[0] ?? 0;
  const m = dateParts[1] ?? 1;
  const d = dateParts[2] ?? 1;
  const formatter = new Intl.DateTimeFormat(locale === 'fa' ? 'fa-IR-u-ca-persian' : 'en-US-u-ca-persian', {
    month: 'long',
    timeZone: 'UTC',
  });
  return formatter.format(new Date(Date.UTC(y, m - 1, d)));
}

export function jalaliDaysInMonth(year: number, month: number): number {
  for (let day = 31; day >= 29; day -= 1) {
    if (jalaliToGregorian(`${year}/${String(month).padStart(2, '0')}/${String(day).padStart(2, '0')}`)) {
      return day;
    }
  }
  return 30;
}

export function formatGregorianInput(value: string): string {
  const digits = normalizeDigits(value).replace(/\D/g, '').slice(0, 8);
  if (digits.length <= 4) return digits;
  if (digits.length <= 6) return `${digits.slice(0, 4)}-${digits.slice(4)}`;
  return `${digits.slice(0, 4)}-${digits.slice(4, 6)}-${digits.slice(6)}`;
}

export function formatJalaliInput(value: string): string {
  const digits = normalizeDigits(value).replace(/\D/g, '').slice(0, 8);
  if (digits.length <= 4) return digits;
  if (digits.length <= 6) return `${digits.slice(0, 4)}/${digits.slice(4)}`;
  return `${digits.slice(0, 4)}/${digits.slice(4, 6)}/${digits.slice(6)}`;
}

export function persianWeekdayOffset(year: number, month: number): number {
  const iso = jalaliToGregorian(`${year}/${String(month).padStart(2, '0')}/01`);
  if (!iso) return 0;
  const dateParts = iso.split('-').map(Number);
  const y = dateParts[0] ?? 0;
  const m = dateParts[1] ?? 1;
  const d = dateParts[2] ?? 1;
  return new Date(Date.UTC(y, m - 1, d)).getUTCDay();
}
