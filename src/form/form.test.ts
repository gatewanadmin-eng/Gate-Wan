import { describe, expect, it } from 'vitest';
import {
  getCategories,
  getCountryOptions,
  getJobOrgOptions,
  getJobs,
  getStatusOptions,
  getSubJobs,
  normalizeSearch,
  searchCountries,
} from './data';
import { EMPTY_PAGE1, isEmployed, validatePage1 } from './validation';

describe('countries', () => {
  it('uses all 195 countries from gatewan_job.json with flag, dial code and native name', () => {
    const list = getCountryOptions('en');
    expect(list).toHaveLength(195);
    const iran = list.find((item) => item.iso2 === 'IR');
    expect(iran?.flag).toBe('🇮🇷');
    expect(iran?.dialCode).toBe('+98');
    expect(iran?.nativeName).toBe('ایران');
    expect(iran?.englishName).toBe('Iran');
  });

  it('searches by English, Persian, native name, code and dial code', () => {
    const list = getCountryOptions('en');
    expect(searchCountries('iran', list).map((item) => item.iso2)).toContain('IR');
    expect(searchCountries('ایران', list).map((item) => item.iso2)).toContain('IR');
    expect(searchCountries('日本', list).map((item) => item.iso2)).toContain('JP');
    expect(searchCountries('IR', list).map((item) => item.iso2)).toContain('IR');
    expect(searchCountries('+98', list).map((item) => item.iso2)).toContain('IR');
    expect(searchCountries('zzz-no-country', list)).toEqual([]);
  });

  it('normalizes Persian and Arabic letters for search', () => {
    expect(normalizeSearch('ایران')).toBe(normalizeSearch('ايران'));
    expect(normalizeSearch('كتاب')).toBe(normalizeSearch('کتاب'));
  });

  it('names follow the current language', () => {
    const faList = getCountryOptions('fa');
    expect(faList.find((item) => item.iso2 === 'IR')?.name).toBe('ایران');
    expect(getCountryOptions('en').find((item) => item.iso2 === 'IR')?.name).toBe('Iran');
  });
});

describe('jobs by country', () => {
  it('Iran has categories, jobs and sub-jobs from the data file', () => {
    const categories = getCategories('IR', 'fa');
    expect(categories.length).toBeGreaterThan(10);
    expect(categories.every((item) => item.label.trim() !== '' && item.icon)).toBe(true);
    const it = categories.find((item) => item.id === 'CAT-01');
    expect(it).toBeDefined();
    const jobs = getJobs('IR', 'CAT-01', 'fa');
    expect(jobs.length).toBeGreaterThan(5);
    expect(jobs.every((item) => item.label.trim() !== '')).toBe(true);
    const subJobs = getSubJobs('IR', jobs[0]!.id, 'fa');
    expect(subJobs.length).toBeGreaterThan(0);
    expect(subJobs.every((item) => item.label.trim() !== '')).toBe(true);
  });

  it('jobs and sub-jobs belong to the selected country only', () => {
    const jobsAd = getJobs('AD', 'CAT-01', 'en').map((item) => item.id);
    const jobsIr = getJobs('IR', 'CAT-01', 'en').map((item) => item.id);
    expect(jobsAd.length).toBeLessThanOrEqual(jobsIr.length);
    expect(getJobs('ZZ', 'CAT-01', 'en')).toEqual([]);
    expect(getCategories('ZZ', 'en')).toEqual([]);
    expect(getSubJobs('IR', 'NOT-A-JOB', 'en')).toEqual([]);
  });

  it('org type, sector and employment options come from the job rules and the country', () => {
    const options = getJobOrgOptions('IR', 'CAT-01', 'J-0101', 'fa');
    expect(options.orgTypes.length).toBeGreaterThan(0);
    expect(options.sectors.length).toBeGreaterThan(0);
    expect(options.employmentTypes.length).toBeGreaterThan(0);
    for (const list of [options.orgTypes, options.sectors, options.employmentTypes]) {
      for (const item of list) {
        expect(item.label.trim()).not.toBe('');
      }
    }
    const ids = options.orgTypes.map((item) => item.id);
    expect(new Set(ids).size).toBe(ids.length);
    // Unknown countries have no allowed org types, so none are offered.
    expect(getJobOrgOptions('ZZ', 'CAT-01', 'J-0101', 'fa').orgTypes).toEqual([]);
  });

  it('statuses come from the data file with emoji and localized names', () => {
    const statuses = getStatusOptions('fa');
    expect(statuses.map((item) => item.key)).toEqual(['student', 'school_student', 'unemployed']);
    expect(statuses[0]?.label).toBe('دانشجو');
    expect(statuses.every((item) => item.emoji !== '')).toBe(true);
  });
});

describe('page 1 validation', () => {
  it('empty form reports country and status', () => {
    expect(validatePage1(EMPTY_PAGE1)).toEqual(['country', 'status']);
  });

  it('student needs the employed / unemployed answer', () => {
    const form = { ...EMPTY_PAGE1, country: 'IR', status: 'student' as const };
    expect(validatePage1(form)).toEqual(['studentWork']);
    expect(isEmployed(form)).toBe(false);
  });

  it('student who is employed needs category and job', () => {
    const form = { ...EMPTY_PAGE1, country: 'IR', status: 'student' as const, studentWork: 'employed' as const };
    expect(isEmployed(form)).toBe(true);
    expect(validatePage1(form)).toEqual(['category', 'job']);
  });

  it('unemployed student is complete without job fields', () => {
    const form = { ...EMPTY_PAGE1, country: 'IR', status: 'student' as const, studentWork: 'unemployed' as const };
    expect(validatePage1(form)).toEqual([]);
  });

  it('employed needs category and job, sub-job and org fields are optional', () => {
    const base = { ...EMPTY_PAGE1, country: 'IR', status: 'employed' as const };
    expect(validatePage1(base)).toEqual(['category', 'job']);
    expect(validatePage1({ ...base, categoryId: 'CAT-01', jobId: 'J-0101' })).toEqual([]);
  });
});
