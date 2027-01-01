import { useEffect, useMemo, useRef, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import { getCountryOptions } from './data';
import {
  EMPTY_PAGE4,
  isValidMobile,
  validatePage4,
  type MobileEntry,
  type Page4ErrorKey,
  type Page4Form,
} from './validation';

const TOTAL_PAGES = 9;

const ERROR_KEYS: Record<Page4ErrorKey, MessageKey> = {
  count: 'form.page4.countError',
  number: 'form.page4.numberError',
  operator: 'form.page4.operatorError',
};

function formatMessage(template: string, values: Record<string, string>): string {
  return template.replace(/\{(\w+)\}/g, (match, name: string) => values[name] ?? match);
}

interface Props {
  onBack: () => void;
  initialValue?: Page4Form;
  countryIso2: string | null;
  onNext?: (form: Page4Form) => void;
  onChange?: (form: Page4Form) => void;
}

function newEntry(index: number): MobileEntry {
  return { id: `m${index}`, number: '', operator: '' };
}

export default function RegistrationPage4({ onBack, initialValue, countryIso2, onNext, onChange }: Props) {
  const onChangeRef = useRef(onChange);
  useEffect(() => {
    onChangeRef.current = onChange;
  });
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page4Form>(initialValue ?? EMPTY_PAGE4);
  const [errors, setErrors] = useState<Page4ErrorKey[]>([]);
  const initializedRef = useRef(false);
  useEffect(() => {
    if (!initializedRef.current && initialValue) {
      setForm(initialValue);
      initializedRef.current = true;
    }
  }, [initialValue]);
  const [validated, setValidated] = useState(false);

  useEffect(() => {
    onChangeRef.current?.(form);
  }, [form]);

  const countryOption = useMemo(
    () => getCountryOptions(locale).find((item) => item.iso2 === countryIso2) ?? null,
    [locale, countryIso2],
  );
  const dialCode = countryOption?.dialCode ?? '';

  const pageLabel = useMemo(
    () =>
      formatMessage(t('form.page'), {
        n: (4).toLocaleString(locale),
        total: TOTAL_PAGES.toLocaleString(locale),
      }),
    [locale, t],
  );

  const updateEntry = (id: string, patch: Partial<MobileEntry>) => {
    setForm((prev) => ({
      ...prev,
      entries: prev.entries.map((entry) => (entry.id === id ? { ...entry, ...patch } : entry)),
    }));
    setValidated(false);
  };

  const addEntry = () => {
    setForm((prev) => {
      if (prev.entries.length >= 5) return prev;
      return { ...prev, entries: [...prev.entries, newEntry(prev.entries.length + 1)] };
    });
    setValidated(false);
  };

  const removeEntry = (id: string) => {
    setForm((prev) => {
      if (prev.entries.length <= 1) return prev;
      const entries = prev.entries.filter((entry) => entry.id !== id);
      if (entries.length <= 1) {
        return { ...prev, entries, sameOperator: false, sharedOperator: '' };
      }
      return { ...prev, entries };
    });
    setValidated(false);
  };

  const handleNext = () => {
    const nextErrors = validatePage4(form, countryIso2);
    setErrors(nextErrors);
    const ok = nextErrors.length === 0;
    setValidated(ok);
    if (ok && onNext) onNext(form);
  };

  const errorFor = (key: Page4ErrorKey): string | undefined =>
    errors.includes(key) ? t(ERROR_KEYS[key]) : undefined;

  return (
    <main className="gw-main gw-form-main">
      <section className="gw-card gw-form-card" aria-labelledby="gw-form-title">
        <div className="gw-form-head">
          <button type="button" className="gw-btn" onClick={onBack}>
            <span aria-hidden="true">{locale === 'fa' ? '→' : '←'}</span> {t('form.back')}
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
            aria-valuenow={4}
            aria-label={pageLabel}
          >
            <div className="gw-progress-bar" style={{ width: `${(4 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <div className="gw-field">
          <span className="gw-field-label">{t('form.page4.mobiles')}</span>
          {countryOption ? (
            <p className="gw-hint">
              {countryOption.flag} {countryOption.name} {dialCode}
            </p>
          ) : (
            <p className="gw-hint">{t('form.page4.selectCountryFirst')}</p>
          )}
          {errorFor('count') ? <p className="gw-error" role="alert">{errorFor('count')}</p> : null}
          {errorFor('number') ? <p className="gw-error" role="alert">{errorFor('number')}</p> : null}

          {form.entries.map((entry, index) => (
            <div key={entry.id} className="gw-card" style={{ padding: 12 }}>
              <div className="gw-field">
                <label className="gw-field-label" htmlFor={`gw-mobile-${entry.id}`}>
                  {formatMessage(t('form.page4.mobile.label'), { n: (index + 1).toLocaleString(locale) })}
                </label>
                <div dir="ltr" style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                  <span className="gw-country-dial" dir="ltr" style={{ flex: 'none' }}>
                    {dialCode}
                  </span>
                  <input
                    id={`gw-mobile-${entry.id}`}
                    className="gw-input"
                    type="tel"
                    inputMode="tel"
                    value={entry.number}
                    onChange={(event) => updateEntry(entry.id, { number: event.target.value })}
                    placeholder={t('form.page4.mobile.placeholder')}
                  />
                </div>
                {!isValidMobile(entry.number, countryIso2) && entry.number.trim() !== '' ? (
                  <p className="gw-error" role="alert">{t('form.page4.mobile.error')}</p>
                ) : null}
              </div>

              {form.sameOperator ? null : (
                <div className="gw-field">
                  <label className="gw-field-label" htmlFor={`gw-operator-${entry.id}`}>
                    {t('form.page4.operator')}
                  </label>
                  <input
                    id={`gw-operator-${entry.id}`}
                    className="gw-input"
                    type="text"
                    value={entry.operator}
                    onChange={(event) => updateEntry(entry.id, { operator: event.target.value })}
                    placeholder={t('form.page4.operator.placeholder')}
                  />
                </div>
              )}

              {form.entries.length > 1 ? (
                <button type="button" className="gw-btn" onClick={() => removeEntry(entry.id)}>
                  {t('form.page4.removeNumber')}
                </button>
              ) : null}
            </div>
          ))}

          {form.entries.length < 5 ? (
            <button type="button" className="gw-btn" onClick={addEntry}>
              {t('form.page4.addNumber')}
            </button>
          ) : null}
        </div>

        {form.entries.length > 1 ? (
          <div className="gw-field">
            <label>
              <input
                type="checkbox"
                checked={form.sameOperator}
                onChange={(event) => setForm((prev) => ({ ...prev, sameOperator: event.target.checked }))}
              />{' '}
              {t('form.page4.sameOperator')}
            </label>
          </div>
        ) : null}

        {form.sameOperator ? (
          <div className="gw-field">
            <label className="gw-field-label" htmlFor="gw-shared-operator">
              {t('form.page4.operator')}
            </label>
            <input
              id="gw-shared-operator"
              className="gw-input"
              type="text"
              value={form.sharedOperator}
              onChange={(event) => setForm((prev) => ({ ...prev, sharedOperator: event.target.value }))}
              placeholder={t('form.page4.operator.placeholder')}
            />
          </div>
        ) : null}

        {errorFor('operator') ? <p className="gw-error" role="alert">{errorFor('operator')}</p> : null}

        <div className="gw-form-actions">
          {validated ? <p className="gw-notice" role="status">{t('form.page4Valid')}</p> : <span />}
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext}>
            {t('form.next')}
          </button>
        </div>
      </section>
    </main>
  );
}