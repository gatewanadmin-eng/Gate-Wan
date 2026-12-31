import { useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import {
  EMPTY_PAGE9,
  validatePage9,
  type Page9ErrorKey,
  type Page9Form,
} from './validation';

const TOTAL_PAGES = 9;
const MAX_SIZE = 10 * 1024 * 1024;

interface Props {
  onBack: () => void;
  initialValue?: Page9Form;
  onComplete: (form: Page9Form) => void;
}

const ERROR_KEYS: Record<Page9ErrorKey, MessageKey> = {
  photo: 'form.page9.error',
};

export default function RegistrationPage9({ onBack, initialValue, onComplete }: Props) {
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page9Form>(initialValue ?? EMPTY_PAGE9);
  const [errors, setErrors] = useState<Page9ErrorKey[]>([]);
  const [sizeError, setSizeError] = useState(false);
  const [typeError, setTypeError] = useState(false);

  const pageLabel = useMemo(
    () => t('form.page').replace('{n}', (9).toLocaleString(locale)).replace('{total}', TOTAL_PAGES.toLocaleString(locale)),
    [locale, t],
  );

  const handleFile = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (!file) return;
    setSizeError(false);
    setTypeError(false);
    if (file.size > MAX_SIZE) {
      setSizeError(true);
      return;
    }
    if (!file.type.startsWith('image/')) {
      setTypeError(true);
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      setForm({ photoDataUrl: String(reader.result), photoName: file.name, photoSize: file.size });
    };
    reader.readAsDataURL(file);
  };

  const handleComplete = () => {
    const nextErrors = validatePage9(form);
    setErrors(nextErrors);
    if (nextErrors.length === 0) onComplete(form);
  };

  const errorFor = (key: Page9ErrorKey): string | undefined =>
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
          <h1 id="gw-form-title" className="gw-form-title">{t('form.page9.title')}</h1>
          <p className="gw-hint">{t('form.page9.hint')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div className="gw-progress" role="progressbar" aria-valuemin={1} aria-valuemax={TOTAL_PAGES} aria-valuenow={9} aria-label={pageLabel}>
            <div className="gw-progress-bar" style={{ width: `${(9 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-photo">{t('form.page9.photo')}</label>
          <input
            id="gw-photo"
            type="file"
            accept="image/jpeg,image/png,image/webp,image/heic,image/gif"
            onChange={handleFile}
            style={{ display: 'none' }}
          />
          {form.photoDataUrl ? (
            <>
              <img src={form.photoDataUrl} alt="profile" style={{ maxWidth: 120, marginTop: 8 }} />
              <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                <button type="button" className="gw-btn" onClick={() => document.getElementById('gw-photo')?.click()}>
                  {t('form.page9.change')}
                </button>
                <button
                  type="button"
                  className="gw-btn"
                  onClick={() => setForm({ photoDataUrl: null, photoName: null, photoSize: 0 })}
                >
                  {t('form.page9.remove')}
                </button>
              </div>
            </>
          ) : (
            <button type="button" className="gw-btn" onClick={() => document.getElementById('gw-photo')?.click()}>
              {t('form.page9.upload')}
            </button>
          )}
          {sizeError ? <p className="gw-error" role="alert">{t('form.page9.sizeError')}</p> : null}
          {typeError ? <p className="gw-error" role="alert">{t('form.page9.typeError')}</p> : null}
          {errorFor('photo') ? <p className="gw-error" role="alert">{errorFor('photo')}</p> : null}
        </div>

        <div className="gw-form-actions">
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleComplete}>
            {t('form.page9.complete')}
          </button>
        </div>
      </section>
    </main>
  );
}
