import { describe, expect, it } from 'vitest';
import { detectLocale, LANGUAGES, localeDir, searchLanguages } from './languages';
import { en, fa, messages, translate } from './messages';

describe('messages', () => {
  it('fa and en have exactly the same keys', () => {
    const enKeys = Object.keys(en).sort();
    const faKeys = Object.keys(fa).sort();
    expect(faKeys).toEqual(enKeys);
  });

  it('no message is empty or only spaces', () => {
    for (const locale of LANGUAGES) {
      for (const [key, value] of Object.entries(messages[locale.code])) {
        expect(value.trim(), `${locale.code}:${key}`).not.toBe('');
      }
    }
  });

  it('translate returns the locale value', () => {
    expect(translate('fa', 'app.tagline')).toBe('دروازه خدمات دیجیتال');
    expect(translate('en', 'app.tagline')).toBe('Digital Services Gateway');
  });

  it('placeholders match between locales', () => {
    const placeholders = (text: string) => [...text.matchAll(/\{(\w+)\}/g)].map((match) => match[1]).sort();
    for (const key of Object.keys(en) as (keyof typeof en)[]) {
      expect(placeholders(fa[key]), key).toEqual(placeholders(en[key]));
    }
  });
});

describe('languages', () => {
  it('system Persian starts in fa', () => {
    expect(detectLocale(['fa-IR', 'en-US'])).toBe('fa');
    expect(detectLocale(['fa'])).toBe('fa');
  });

  it('any non-Persian system language starts in en', () => {
    expect(detectLocale(['ar-SA'])).toBe('en');
    expect(detectLocale(['de-DE', 'fa-IR'])).toBe('en');
    expect(detectLocale([])).toBe('en');
    expect(detectLocale(['', '  '])).toBe('en');
  });

  it('direction is rtl for fa and ltr for en', () => {
    expect(localeDir('fa')).toBe('rtl');
    expect(localeDir('en')).toBe('ltr');
  });

  it('language search finds by native name, English name and code', () => {
    expect(searchLanguages('فارسی').map((item) => item.code)).toEqual(['fa']);
    expect(searchLanguages('persian').map((item) => item.code)).toEqual(['fa']);
    expect(searchLanguages('EN').map((item) => item.code)).toEqual(['en']);
    expect(searchLanguages('')).toHaveLength(LANGUAGES.length);
    expect(searchLanguages('zzz')).toEqual([]);
  });
});
