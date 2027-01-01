export type Locale = 'fa' | 'en';
export type Direction = 'rtl' | 'ltr';

export interface LanguageInfo {
  code: Locale;
  /** English name, used for search. */
  name: string;
  /** Name in the language itself. */
  nativeName: string;
  dir: Direction;
}

export const LANGUAGES: readonly LanguageInfo[] = [
  { code: 'fa', name: 'Persian', nativeName: 'فارسی', dir: 'rtl' },
  { code: 'en', name: 'English', nativeName: 'English', dir: 'ltr' },
];

export const DEFAULT_LOCALE: Locale = 'en';

export function localeDir(locale: Locale): Direction {
  return LANGUAGES.find((item) => item.code === locale)?.dir ?? 'ltr';
}

/**
 * First language of the system decides the start language.
 * Persian starts in fa. Everything else starts in English.
 */
export function detectLocale(systemLanguages: readonly string[]): Locale {
  const first = systemLanguages.find((tag) => tag.trim() !== '');
  if (!first) return DEFAULT_LOCALE;
  return first.trim().toLowerCase().startsWith('fa') ? 'fa' : DEFAULT_LOCALE;
}

export function searchLanguages(query: string, list: readonly LanguageInfo[] = LANGUAGES): LanguageInfo[] {
  const q = query.trim().toLowerCase();
  if (q === '') return [...list];
  return list.filter(
    (item) =>
      item.nativeName.toLowerCase().includes(q) ||
      item.name.toLowerCase().includes(q) ||
      item.code.toLowerCase().includes(q),
  );
}
