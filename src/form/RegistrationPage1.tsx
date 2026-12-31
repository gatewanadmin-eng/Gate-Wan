import { useMemo, useState } from 'react';
import { LanguageDialog } from '../components/LanguageDialog';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import { CountryDialog } from './CountryDialog';
import { OptionList } from './OptionList';
import { getCategories, getCountryOptions, getJobOrgOptions, getJobs, getStatusOptions, getSubJobs } from './data';
import {
  EMPTY_PAGE1,
  isEmployed,
  isStudentStatus,
  validatePage1,
  type FieldErrorKey,
  type Page1Form,
  type StatusKey,
  type StudentWork,
} from './validation';

const TOTAL_PAGES = 9;
const ERROR_KEYS: Record<FieldErrorKey, MessageKey> = {
  country: 'form.country.error',
  status: 'form.status.error',
  studentWork: 'form.status.workError',
  category: 'form.job.categoryError',
  job: 'form.job.jobError',
};

function formatMessage(template: string, values: Record<string, string>): string {
  return template.replace(/\{(\w+)\}/g, (match, name: string) => values[name] ?? match);
}

interface Props {
  onBack: () => void;
}

export default function RegistrationPage1({ onBack }: Props) {
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page1Form>(EMPTY_PAGE1);
  const [errors, setErrors] = useState<FieldErrorKey[]>([]);
  const [validated, setValidated] = useState(false);
  const [countryOpen, setCountryOpen] = useState(false);
  const [langOpen, setLangOpen] = useState(false);

  const countryOptions = useMemo(() => getCountryOptions(locale), [locale]);
  const statusOptions = useMemo(() => getStatusOptions(locale), [locale]);
  const selectedCountry = useMemo(
    () => countryOptions.find((item) => item.iso2 === form.country) ?? null,
    [countryOptions, form.country],
  );
  const categories = useMemo(
    () => (form.country ? getCategories(form.country, locale) : []),
    [form.country, locale],
  );
  const jobs = useMemo(
    () => (form.country && form.categoryId ? getJobs(form.country, form.categoryId, locale) : []),
    [form.country, form.categoryId, locale],
  );
  const subJobs = useMemo(
    () => (form.country && form.jobId ? getSubJobs(form.country, form.jobId, locale) : []),
    [form.country, form.jobId, locale],
  );
  const orgOptions = useMemo(
    () =>
      form.country && form.categoryId && form.jobId
        ? getJobOrgOptions(form.country, form.categoryId, form.jobId, locale)
        : null,
    [form.country, form.categoryId, form.jobId, locale],
  );

  const employed = isEmployed(form);
  const askWork = isStudentStatus(form.status);
  const unemployedStatus = statusOptions.find((item) => item.key === 'unemployed');

  const errorFor = (key: FieldErrorKey): string | undefined =>
    errors.includes(key) ? t(ERROR_KEYS[key]) : undefined;

  const pageLabel = formatMessage(t('form.page'), {
    n: (1).toLocaleString(locale),
    total: TOTAL_PAGES.toLocaleString(locale),
  });

  const change = (patch: Partial<Page1Form>, clearErrors: FieldErrorKey[]) => {
    setForm((prev) => ({ ...prev, ...patch }));
    setErrors((prev) => prev.filter((key) => !clearErrors.includes(key)));
    setValidated(false);
  };

  const clearJobFields: Partial<Page1Form> = {
    categoryId: null,
    jobId: null,
    subJobId: null,
    orgTypeId: null,
    sectorId: null,
    employmentTypeId: null,
  };

  const chooseCountry = (iso2: string) => {
    change({ country: iso2, ...clearJobFields }, ['country', 'category', 'job']);
  };

  const chooseStatus = (status: StatusKey) => {
    const next = { status, studentWork: isStudentStatus(status) ? form.studentWork : null };
    const stillEmployed = isEmployed(next);
    change(stillEmployed ? next : { ...next, ...clearJobFields }, stillEmployed ? ['status', 'studentWork'] : ['status', 'studentWork', 'category', 'job']);
  };

  const chooseStudentWork = (work: StudentWork) => {
    if (work === 'employed') {
      change({ studentWork: work }, ['studentWork']);
    } else {
      change({ studentWork: work, ...clearJobFields }, ['studentWork', 'category', 'job']);
    }
  };

  const chooseCategory = (categoryId: string) => {
    change({ categoryId, jobId: null, subJobId: null, orgTypeId: null, sectorId: null, employmentTypeId: null }, ['category', 'job']);
  };

  const chooseJob = (jobId: string) => {
    change({ jobId, subJobId: null, orgTypeId: null, sectorId: null, employmentTypeId: null }, ['job']);
  };

  const handleNext = () => {
    const nextErrors = validatePage1(form);
    setErrors(nextErrors);
    setValidated(nextErrors.length === 0);
  };

  const statusButton = (option: { key: StatusKey; label: string; emoji: string }) => {
    const active = form.status === option.key;
    return (
      <button
        key={option.key}
        type="button"
        className={`gw-chip gw-status-chip${active ? ' is-active' : ''}`}
        aria-pressed={active}
        onClick={() => chooseStatus(option.key)}
      >
        <span aria-hidden="true">{option.emoji}</span> {option.label}
      </button>
    );
  };

  return (
    <main className="gw-main gw-form-main">
      <section className="gw-card gw-form-card" aria-labelledby="gw-form-title">
        <div className="gw-form-head">
          <button type="button" className="gw-btn" onClick={onBack}>
            <span aria-hidden="true">{locale === 'fa' ? '→' : '←'}</span> {t('form.back')}
          </button>
          <button type="button" className="gw-btn" onClick={() => setLangOpen(true)}>
            <span>{locale === 'fa' ? 'فارسی' : 'English'}</span>
            <span className="gw-btn-hint">{t('language.change')}</span>
          </button>
        </div>

        <div className="gw-form-heading">
          <h1 id="gw-form-title" className="gw-form-title">
            {t('form.startTitle')}
          </h1>
          <p className="gw-form-meta">{t('form.estimatedTime')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div
            className="gw-progress"
            role="progressbar"
            aria-valuemin={1}
            aria-valuemax={TOTAL_PAGES}
            aria-valuenow={1}
            aria-label={pageLabel}
          >
            <div className="gw-progress-bar" style={{ width: `${(1 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        {/* ---------- Country ---------- */}
        <div className="gw-field">
          <span className="gw-field-label" id="gw-country-label">
            {t('form.country.label')}
          </span>
          <button
            type="button"
            className={`gw-country-button${errors.includes('country') ? ' has-error' : ''}`}
            onClick={() => setCountryOpen(true)}
            aria-labelledby="gw-country-label gw-country-value"
            aria-describedby={errors.includes('country') ? 'gw-country-error' : undefined}
          >
            {selectedCountry ? (
              <>
                <span className="gw-country-flag" aria-hidden="true">
                  {selectedCountry.flag}
                </span>
                <span className="gw-country-name" id="gw-country-value">
                  {selectedCountry.name}
                </span>
                <span className="gw-country-dial" dir="ltr">
                  {selectedCountry.dialCode}
                </span>
                <span className="gw-country-change">{t('form.country.change')}</span>
              </>
            ) : (
              <span className="gw-country-placeholder" id="gw-country-value">
                {t('form.country.placeholder')}
              </span>
            )}
          </button>
          {errors.includes('country') ? (
            <p className="gw-error" id="gw-country-error" role="alert">
              {errorFor('country')}
            </p>
          ) : null}
        </div>

        {/* ---------- Status ---------- */}
        <div className="gw-field">
          <span className="gw-field-label" id="gw-status-label">
            {t('form.status.label')}
          </span>
          <div className="gw-chip-grid" role="group" aria-labelledby="gw-status-label">
            {statusOptions.map((option) => statusButton(option))}
            {statusButton({
              key: 'employed',
              label: t('form.status.employed'),
              emoji: '💼',
            })}
          </div>
          {errors.includes('status') ? (
            <p className="gw-error" role="alert">
              {errorFor('status')}
            </p>
          ) : null}

          {askWork ? (
            <div className="gw-subfield">
              <span className="gw-field-label" id="gw-work-label">
                {t('form.status.workQuestion')}
              </span>
              <div className="gw-chip-grid" role="group" aria-labelledby="gw-work-label">
                <button
                  type="button"
                  className={`gw-chip gw-status-chip${form.studentWork === 'employed' ? ' is-active' : ''}`}
                  aria-pressed={form.studentWork === 'employed'}
                  onClick={() => chooseStudentWork('employed')}
                >
                  <span aria-hidden="true">💼</span> {t('form.status.employed')}
                </button>
                {unemployedStatus ? (
                  <button
                    type="button"
                    className={`gw-chip gw-status-chip${form.studentWork === 'unemployed' ? ' is-active' : ''}`}
                    aria-pressed={form.studentWork === 'unemployed'}
                    onClick={() => chooseStudentWork('unemployed')}
                  >
                    <span aria-hidden="true">{unemployedStatus.emoji}</span> {unemployedStatus.label}
                  </button>
                ) : null}
              </div>
              {errors.includes('studentWork') ? (
                <p className="gw-error" role="alert">
                  {errorFor('studentWork')}
                </p>
              ) : null}
            </div>
          ) : null}
        </div>

        {/* ---------- Job information (only when employed) ---------- */}
        {employed ? (
          <div className="gw-job-section">
            <h2 className="gw-section-title">{t('form.job.section')}</h2>

            {!form.country ? (
              <p className="gw-hint">{t('form.job.selectCountryFirst')}</p>
            ) : (
              <>
                <OptionList
                  key={`cat-${form.country}`}
                  label={t('form.job.category')}
                  options={categories}
                  value={form.categoryId}
                  onChange={chooseCategory}
                  searchPlaceholder={t('form.job.categorySearch')}
                  noResultText={t('form.job.noResult')}
                  error={errorFor('category')}
                />
                {form.categoryId ? (
                  <OptionList
                    key={`job-${form.country}-${form.categoryId}`}
                    label={t('form.job.job')}
                    options={jobs}
                    value={form.jobId}
                    onChange={chooseJob}
                    searchPlaceholder={t('form.job.jobSearch')}
                    noResultText={t('form.job.noResult')}
                    error={errorFor('job')}
                  />
                ) : null}
                {form.jobId ? (
                  <OptionList
                    key={`sub-${form.jobId}`}
                    label={t('form.job.subJob')}
                    options={subJobs}
                    value={form.subJobId}
                    onChange={(subJobId) => change({ subJobId }, [])}
                    searchPlaceholder={t('form.job.subJobSearch')}
                    noResultText={t('form.job.noResult')}
                  />
                ) : null}
                {orgOptions ? (
                  <div className="gw-select-grid">
                    <label className="gw-field">
                      <span className="gw-field-label">{t('form.org.type')}</span>
                      <select
                        className="gw-input gw-select"
                        value={form.orgTypeId ?? ''}
                        onChange={(event) => change({ orgTypeId: event.target.value || null }, [])}
                      >
                        <option value="">{t('form.org.none')}</option>
                        {orgOptions.orgTypes.map((option) => (
                          <option key={option.id} value={option.id}>
                            {option.label}
                          </option>
                        ))}
                      </select>
                    </label>
                    <label className="gw-field">
                      <span className="gw-field-label">{t('form.org.sector')}</span>
                      <select
                        className="gw-input gw-select"
                        value={form.sectorId ?? ''}
                        onChange={(event) => change({ sectorId: event.target.value || null }, [])}
                      >
                        <option value="">{t('form.org.none')}</option>
                        {orgOptions.sectors.map((option) => (
                          <option key={option.id} value={option.id}>
                            {option.label}
                          </option>
                        ))}
                      </select>
                    </label>
                    <label className="gw-field">
                      <span className="gw-field-label">{t('form.org.employment')}</span>
                      <select
                        className="gw-input gw-select"
                        value={form.employmentTypeId ?? ''}
                        onChange={(event) => change({ employmentTypeId: event.target.value || null }, [])}
                      >
                        <option value="">{t('form.org.none')}</option>
                        {orgOptions.employmentTypes.map((option) => (
                          <option key={option.id} value={option.id}>
                            {option.label}
                          </option>
                        ))}
                      </select>
                    </label>
                  </div>
                ) : null}
              </>
            )}
          </div>
        ) : null}

        <div className="gw-form-actions">
          {validated ? (
            <p className="gw-notice" role="status">
              {t('form.page1Valid')}
            </p>
          ) : (
            <span />
          )}
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext}>
            {t('form.next')}
          </button>
        </div>
      </section>

      {countryOpen ? (
        <CountryDialog
          options={countryOptions}
          selected={form.country}
          onSelect={chooseCountry}
          onClose={() => setCountryOpen(false)}
        />
      ) : null}
      {langOpen ? <LanguageDialog onClose={() => setLangOpen(false)} /> : null}
    </main>
  );
}
