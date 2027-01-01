import { useEffect, useMemo, useRef, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import MapPicker from './MapPicker';
import {
  EMPTY_PAGE5,
  validatePage5,
  type GeoPoint,
  type Page5ErrorKey,
  type Page5Form,
} from './validation';

const TOTAL_PAGES = 9;

const ERROR_KEYS: Record<Page5ErrorKey, MessageKey> = {
  postalCode: 'form.page5.postalCode.error',
  address: 'form.page5.address.error',
  home: 'form.page5.home.error',
  work: 'form.page5.work.error',
};

function formatMessage(template: string, values: Record<string, string>): string {
  return template.replace(/\{(\w+)\}/g, (match, name: string) => values[name] ?? match);
}

interface Props {
  onBack: () => void;
  initialValue?: Page5Form;
  employed: boolean;
  onNext?: (form: Page5Form) => void;
  onChange?: (form: Page5Form) => void;
}

export default function RegistrationPage5({ onBack, initialValue, employed, onNext, onChange }: Props) {
  const onChangeRef = useRef(onChange);
  useEffect(() => {
    onChangeRef.current = onChange;
  }, [onChange]);
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page5Form>(initialValue ?? EMPTY_PAGE5);
  const [errors, setErrors] = useState<Page5ErrorKey[]>([]);
  const [validated, setValidated] = useState(false);

  useEffect(() => {
    onChangeRef.current?.(form);
  }, [form]);

  const pageLabel = useMemo(
    () =>
      formatMessage(t('form.page'), {
        n: (5).toLocaleString(locale),
        total: TOTAL_PAGES.toLocaleString(locale),
      }),
    [locale, t],
  );

  const setField = <K extends keyof Page5Form>(key: K, value: Page5Form[K]) => {
    setForm((prev) => ({ ...prev, [key]: value }));
    setValidated(false);
  };

  const setPoint = (key: 'home' | 'work', point: GeoPoint) => {
    setField(key, point);
  };

  const handleNext = () => {
    const nextErrors = validatePage5(form, employed);
    setErrors(nextErrors);
    const ok = nextErrors.length === 0;
    setValidated(ok);
    if (ok) onNext?.(form);
  };

  const errorFor = (key: Page5ErrorKey): string | undefined =>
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
            {t('form.page5.title')}
          </h1>
          <p className="gw-form-meta">{t('form.estimatedTime')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div
            className="gw-progress"
            role="progressbar"
            aria-valuemin={1}
            aria-valuemax={TOTAL_PAGES}
            aria-valuenow={5}
            aria-label={pageLabel}
          >
            <div className="gw-progress-bar" style={{ width: `${(5 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-postal-code">
            {t('form.page5.postalCode')}
          </label>
          <input
            id="gw-postal-code"
            className="gw-input"
            type="text"
            value={form.postalCode}
            disabled={form.noPostalCode}
            onChange={(event) => setField('postalCode', event.target.value)}
          />
          <label className="gw-check-row">
            <input
              type="checkbox"
              checked={form.noPostalCode}
              onChange={(event) => {
                const checked = event.target.checked;
                setForm((prev) => ({
                  ...prev,
                  noPostalCode: checked,
                  postalCode: checked ? '' : prev.postalCode,
                }));
                setValidated(false);
              }}
            />{' '}
            {t('form.page5.noPostalCode')}
          </label>
          {errorFor('postalCode') ? (
            <p className="gw-error" role="alert">
              {errorFor('postalCode')}
            </p>
          ) : null}
        </div>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-address">
            {t('form.page5.address')}
          </label>
          <textarea
            id="gw-address"
            className="gw-input"
            rows={2}
            value={form.address}
            onChange={(event) => setField('address', event.target.value)}
          />
          {errorFor('address') ? (
            <p className="gw-error" role="alert">
              {errorFor('address')}
            </p>
          ) : null}
        </div>

        <MapPicker label={t('form.page5.home')} variant="home" value={form.home} onChange={(point) => setPoint('home', point)} />
        {errorFor('home') ? (
          <p className="gw-error" role="alert">
            {errorFor('home')}
          </p>
        ) : null}

        {employed ? (
          <>
            <MapPicker label={t('form.page5.work')} variant="work" value={form.work} onChange={(point) => setPoint('work', point)} />
            {errorFor('work') ? (
              <p className="gw-error" role="alert">
                {errorFor('work')}
              </p>
            ) : null}
          </>
        ) : null}

        <div className="gw-form-actions">
          {validated ? (
            <p className="gw-notice" role="status">
              {t('form.page5Valid')}
            </p>
          ) : (
            <span />
          )}
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext}>
            {t('form.next')}
          </button>
        </div>
      </section>
    </main>
  );
}
