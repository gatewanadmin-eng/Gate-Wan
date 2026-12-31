import rawJson from '../../assets/data/gatewan_job.json?raw';
import { countries as countryFacts, getEmojiFlag, type ICountry, type TCountryCode } from 'countries-list';
import { getCountryCallingCode, type CountryCode } from 'libphonenumber-js';
import type { Locale } from '../i18n/languages';
import type { StatusKey } from './validation';

/*
 * Read-only view over assets/data/gatewan_job.json.
 * The source file is never changed. Its content is parsed once, on first use.
 */

interface Localized {
  en: { name: string };
  fa: { name: string };
}

interface RawSubJob {
  sub_job_id: string;
  sort_order: number;
  i18n: Localized;
}

interface RawJob {
  job_id: string;
  category_id: string;
  sort_order: number;
  i18n: Localized;
  sub_jobs: RawSubJob[];
}

interface RawCategory {
  category_id: string;
  sort_order: number;
  i18n: Localized;
}

interface RawOrgType {
  org_type_id: string;
  sort_order: number;
  i18n: Localized;
}

interface RawSector {
  sector_id: string;
  sort_order: number;
  i18n: Localized;
}

interface RawEmploymentType {
  employment_type_id: string;
  sort_order: number;
  i18n: Localized;
}

interface RawStatus {
  key: string;
  emoji: string;
  sort_order: number;
  i18n: Localized;
}

interface RawCountry {
  iso2: string;
  iso3: string;
  i18n: Localized;
  jobs: { job_id: string; sub_job_ids: string[] }[];
  org_types: { org_type_id: string; sort_order: number }[];
}

type RuleKind = 'org_types' | 'sectors' | 'employment_types';

interface RawRule {
  level: 'global' | 'category' | 'job';
  category_id: string | null;
  job_id: string | null;
  has_org_types: number;
  has_sectors: number;
  has_employment_types: number;
  org_types?: { org_type_id: string; sort_order: number }[];
  sectors?: { sector_id: string; sort_order: number }[];
  employment_types?: { employment_type_id: string; sort_order: number }[];
}

interface RawData {
  countries: RawCountry[];
  categories: RawCategory[];
  jobs: RawJob[];
  org_types: RawOrgType[];
  economic_sectors: RawSector[];
  employment_types: RawEmploymentType[];
  registration_statuses: RawStatus[];
  org_rules: RawRule[];
}

const HAS_FIELD: Record<RuleKind, 'has_org_types' | 'has_sectors' | 'has_employment_types'> = {
  org_types: 'has_org_types',
  sectors: 'has_sectors',
  employment_types: 'has_employment_types',
};

/** Emoji icons for job categories. Presentation only; the data file has no icon field. */
const CATEGORY_ICONS: Record<string, string> = {
  'CAT-VA-01': '⛪',
  'CAT-01': '💻',
  'CAT-02': '🩺',
  'CAT-03': '📚',
  'CAT-04': '📊',
  'CAT-05': '⚖️',
  'CAT-06': '🏗️',
  'CAT-07': '🔧',
  'CAT-08': '🚚',
  'CAT-09': '🛒',
  'CAT-10': '🍽️',
  'CAT-11': '🧹',
  'CAT-12': '🎬',
  'CAT-13': '🌾',
  'CAT-14': '🌲',
  'CAT-15': '🚢',
  'CAT-16': '🚆',
  'CAT-17': '⛏️',
  'CAT-18': '🎖️',
  'CAT-IR-01': '🏪',
  'CAT-19': '🏅',
  'CAT-20': '🎨',
  'CAT-21': '🎉',
  'CAT-22': '🐾',
  'CAT-23': '🏠',
  'CAT-24': '🌱',
  'CAT-25': '🔬',
  'CAT-26': '🤝',
};

const DEFAULT_CATEGORY_ICON = '💼';
const KNOWN_STATUS_KEYS: readonly string[] = ['student', 'school_student', 'unemployed'];

export interface Option {
  id: string;
  label: string;
  icon?: string;
}

export interface CountryOption {
  iso2: string;
  /** Name in the current app language. */
  name: string;
  englishName: string;
  nativeName: string;
  /** Example: +98 */
  dialCode: string;
  flag: string;
  /** Normalized text used for search. */
  search: string;
}

export interface StatusOption {
  key: StatusKey;
  label: string;
  emoji: string;
}

export interface JobOrgOptions {
  orgTypes: Option[];
  sectors: Option[];
  employmentTypes: Option[];
}

interface IndexedData {
  countries: RawCountry[];
  countryByIso: Map<string, RawCountry>;
  categories: RawCategory[];
  jobs: RawJob[];
  jobById: Map<string, RawJob>;
  orgTypes: Map<string, RawOrgType>;
  sectors: Map<string, RawSector>;
  employmentTypes: Map<string, RawEmploymentType>;
  statuses: RawStatus[];
  globalRule: RawRule | undefined;
  categoryRules: Map<string, RawRule>;
  jobRules: Map<string, RawRule>;
}

export function normalizeSearch(value: string): string {
  return value
    .toLowerCase()
    .replace(/[يى]/g, 'ی')
    .replace(/ك/g, 'ک')
    .replace(/[۰-۹]/g, (digit) => String('۰۱۲۳۴۵۶۷۸۹'.indexOf(digit)))
    .replace(/[٠-٩]/g, (digit) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(digit)))
    .replace(/[\u200c\u200e\u200f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function localizedName(i18n: Localized, locale: Locale): string {
  return i18n[locale].name || i18n.en.name;
}

let index: IndexedData | null = null;

function getIndex(): IndexedData {
  if (index) return index;
  const raw = JSON.parse(rawJson) as RawData;
  const categoryRules = new Map<string, RawRule>();
  const jobRules = new Map<string, RawRule>();
  let globalRule: RawRule | undefined;
  for (const rule of raw.org_rules) {
    if (rule.level === 'global') globalRule = rule;
    else if (rule.level === 'category' && rule.category_id) categoryRules.set(rule.category_id, rule);
    else if (rule.level === 'job' && rule.job_id) jobRules.set(rule.job_id, rule);
  }
  index = {
    countries: raw.countries,
    countryByIso: new Map(raw.countries.map((item) => [item.iso2, item])),
    categories: raw.categories,
    jobs: raw.jobs,
    jobById: new Map(raw.jobs.map((item) => [item.job_id, item])),
    orgTypes: new Map(raw.org_types.map((item) => [item.org_type_id, item])),
    sectors: new Map(raw.economic_sectors.map((item) => [item.sector_id, item])),
    employmentTypes: new Map(raw.employment_types.map((item) => [item.employment_type_id, item])),
    statuses: raw.registration_statuses,
    globalRule,
    categoryRules,
    jobRules,
  };
  return index;
}

const countryJobsCache = new Map<string, Map<string, Set<string>>>();

/** Jobs of one country: job id -> allowed sub-job ids. */
function countryJobs(iso2: string): Map<string, Set<string>> {
  const cached = countryJobsCache.get(iso2);
  if (cached) return cached;
  const data = getIndex();
  const map = new Map<string, Set<string>>();
  const country = data.countryByIso.get(iso2);
  for (const item of country?.jobs ?? []) {
    if (data.jobById.has(item.job_id)) map.set(item.job_id, new Set(item.sub_job_ids));
  }
  countryJobsCache.set(iso2, map);
  return map;
}

function dialCodeFor(iso2: string, fallbackPhone: readonly number[] | undefined): string {
  try {
    return `+${getCountryCallingCode(iso2 as CountryCode)}`;
  } catch {
    const first = fallbackPhone?.[0];
    return first === undefined ? '' : `+${first}`;
  }
}

const countryOptionsCache = new Map<Locale, CountryOption[]>();

export function getCountryOptions(locale: Locale): CountryOption[] {
  const cached = countryOptionsCache.get(locale);
  if (cached) return cached;
  const data = getIndex();
  const facts = countryFacts as Record<string, ICountry | undefined>;
  const list = data.countries.map((country) => {
    const fact = facts[country.iso2];
    const factCode = country.iso2 as TCountryCode;
    const name = localizedName(country.i18n, locale);
    const englishName = country.i18n.en.name;
    const nativeName = fact?.native ?? name;
    const dialCode = dialCodeFor(country.iso2, fact?.phone);
    const search = normalizeSearch(
      [
        name,
        englishName,
        country.i18n.fa.name,
        nativeName,
        fact?.name ?? '',
        ...(fact?.alias ?? []),
        country.iso2,
        country.iso3,
        dialCode,
      ].join(' '),
    );
    return {
      iso2: country.iso2,
      name,
      englishName,
      nativeName,
      dialCode,
      flag: getEmojiFlag(factCode),
      search,
    };
  });
  list.sort((a, b) => a.name.localeCompare(b.name, locale));
  countryOptionsCache.set(locale, list);
  return list;
}

export function searchCountries(query: string, options: readonly CountryOption[]): CountryOption[] {
  const q = normalizeSearch(query);
  if (!q) return [...options];
  return options.filter((item) => item.search.includes(q));
}

export function getCategories(countryIso2: string, locale: Locale): Option[] {
  const data = getIndex();
  const jobs = countryJobs(countryIso2);
  const used = new Set<string>();
  for (const job of data.jobs) {
    if (jobs.has(job.job_id)) used.add(job.category_id);
  }
  return data.categories
    .filter((category) => used.has(category.category_id))
    .slice()
    .sort((a, b) => a.sort_order - b.sort_order)
    .map((category) => ({
      id: category.category_id,
      label: localizedName(category.i18n, locale),
      icon: CATEGORY_ICONS[category.category_id] ?? DEFAULT_CATEGORY_ICON,
    }));
}

export function getJobs(countryIso2: string, categoryId: string, locale: Locale): Option[] {
  const data = getIndex();
  const jobs = countryJobs(countryIso2);
  const icon = CATEGORY_ICONS[categoryId] ?? DEFAULT_CATEGORY_ICON;
  return data.jobs
    .filter((job) => job.category_id === categoryId && jobs.has(job.job_id))
    .sort((a, b) => a.sort_order - b.sort_order)
    .map((job) => ({ id: job.job_id, label: localizedName(job.i18n, locale), icon }));
}

export function getSubJobs(countryIso2: string, jobId: string, locale: Locale): Option[] {
  const data = getIndex();
  const allowed = countryJobs(countryIso2).get(jobId);
  const job = data.jobById.get(jobId);
  if (!allowed || !job) return [];
  return job.sub_jobs
    .filter((subJob) => allowed.has(subJob.sub_job_id))
    .sort((a, b) => a.sort_order - b.sort_order)
    .map((subJob) => ({ id: subJob.sub_job_id, label: localizedName(subJob.i18n, locale) }));
}

/** Most specific rule that defines the field wins: job, then category, then global. */
function effectiveRule(kind: RuleKind, jobId: string, categoryId: string): RawRule | undefined {
  const data = getIndex();
  const jobRule = data.jobRules.get(jobId);
  if (jobRule && jobRule[HAS_FIELD[kind]] === 1) return jobRule;
  const categoryRule = data.categoryRules.get(categoryId);
  if (categoryRule && categoryRule[HAS_FIELD[kind]] === 1) return categoryRule;
  return data.globalRule;
}

export function getJobOrgOptions(
  countryIso2: string,
  categoryId: string,
  jobId: string,
  locale: Locale,
): JobOrgOptions {
  const data = getIndex();
  const country = data.countryByIso.get(countryIso2);
  const allowedOrgTypes = new Set((country?.org_types ?? []).map((item) => item.org_type_id));

  const orgRule = effectiveRule('org_types', jobId, categoryId);
  const orgTypes = (orgRule?.org_types ?? [])
    .filter((item) => allowedOrgTypes.has(item.org_type_id))
    .sort((a, b) => a.sort_order - b.sort_order)
    .flatMap((item) => {
      const entry = data.orgTypes.get(item.org_type_id);
      return entry ? [{ id: entry.org_type_id, label: localizedName(entry.i18n, locale) }] : [];
    });

  const sectorRule = effectiveRule('sectors', jobId, categoryId);
  const sectors = (sectorRule?.sectors ?? [])
    .sort((a, b) => a.sort_order - b.sort_order)
    .flatMap((item) => {
      const entry = data.sectors.get(item.sector_id);
      return entry ? [{ id: entry.sector_id, label: localizedName(entry.i18n, locale) }] : [];
    });

  const employmentRule = effectiveRule('employment_types', jobId, categoryId);
  const employmentTypes = (employmentRule?.employment_types ?? [])
    .sort((a, b) => a.sort_order - b.sort_order)
    .flatMap((item) => {
      const entry = data.employmentTypes.get(item.employment_type_id);
      return entry ? [{ id: entry.employment_type_id, label: localizedName(entry.i18n, locale) }] : [];
    });

  return { orgTypes, sectors, employmentTypes };
}

export function getStatusOptions(locale: Locale): StatusOption[] {
  const data = getIndex();
  return data.statuses
    .filter((status) => KNOWN_STATUS_KEYS.includes(status.key))
    .sort((a, b) => a.sort_order - b.sort_order)
    .map((status) => ({
      key: status.key as StatusKey,
      label: localizedName(status.i18n, locale),
      emoji: status.emoji,
    }));
}
