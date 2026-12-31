import type { Locale } from './languages';

/** Source of truth for message keys. Every locale must have exactly these keys. */
export const en = {
  'app.tagline': 'Digital Services Gateway',
  'settings.title': 'Settings',
  'theme.label': 'Theme',
  'theme.system': 'System',
  'theme.light': 'Light',
  'theme.dark': 'Dark',
  'language.label': 'Language',
  'language.change': 'Change language',
  'language.search': 'Search language',
  'language.close': 'Close',
  'language.noResult': 'No language found',
  'language.current': 'Current language',
  'graphics.label': 'Graphics level',
  'graphics.low': 'Low',
  'graphics.medium': 'Medium',
  'graphics.high': 'High',
  'sim.banner': 'Test build: enter test data only',
  'sim.platform': 'Preview as',
  'sim.simulated': 'Simulated',
  'sim.featureNote': 'Device features are simulated in this web test build.',
  'platform.android': 'Android',
  'platform.ios': 'iOS',
  'platform.windows': 'Windows',
  'platform.linux': 'Linux',
  'platform.macos': 'macOS',
} as const;

export type MessageKey = keyof typeof en;

export const fa: Record<MessageKey, string> = {
  'app.tagline': 'دروازه خدمات دیجیتال',
  'settings.title': 'تنظیمات',
  'theme.label': 'تم',
  'theme.system': 'هماهنگ با سیستم',
  'theme.light': 'روشن',
  'theme.dark': 'تاریک',
  'language.label': 'زبان',
  'language.change': 'تغییر زبان',
  'language.search': 'جست‌وجوی زبان',
  'language.close': 'بستن',
  'language.noResult': 'زبانی پیدا نشد',
  'language.current': 'زبان فعلی',
  'graphics.label': 'سطح گرافیک',
  'graphics.low': 'ضعیف',
  'graphics.medium': 'متوسط',
  'graphics.high': 'قوی',
  'sim.banner': 'فقط داده ساختگی وارد کنید',
  'sim.platform': 'نمایش برای',
  'sim.simulated': 'شبیه‌سازی',
  'sim.featureNote': 'امکانات دستگاه در این نسخه وب آزمایشی شبیه‌سازی شده است.',
  'platform.android': 'Android',
  'platform.ios': 'iOS',
  'platform.windows': 'Windows',
  'platform.linux': 'Linux',
  'platform.macos': 'macOS',
};

export const messages: Record<Locale, Record<MessageKey, string>> = { fa, en };

export function translate(locale: Locale, key: MessageKey): string {
  return messages[locale][key];
}
