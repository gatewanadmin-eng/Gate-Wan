import { useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import {
  validatePage8,
  type Page8ErrorKey,
  type Page8Form,
  type Page8Word,
} from './validation';

const TOTAL_PAGES = 9;

interface Props {
  onBack: () => void;
  initialValue?: Page8Form;
  phrase: string;
  onNext: (form: Page8Form) => void;
}



export default function RegistrationPage8({ onBack, initialValue, phrase, onNext }: Props) {
  const { t, locale } = useI18n();
  const [words] = useState<Page8Word[]>(() => {
    if (initialValue && initialValue.words.length > 0) return initialValue.words;
    const list = phrase.trim().split(/\s+/);
    const picked: Page8Word[] = [];
    const used = new Set<number>();
    while (picked.length < 5 && picked.length < list.length) {
      const idx = Math.floor(Math.random() * list.length);
      if (used.has(idx)) continue;
      used.add(idx);
      picked.push({ index: idx + 1, word: list[idx]! });
    }
    return picked;
  });
  const [confirmed, setConfirmed] = useState<boolean>(initialValue?.confirmed ?? false);
  const [showForgot, setShowForgot] = useState(false);
  const [errors, setErrors] = useState<Page8ErrorKey[]>([]);

  const form: Page8Form = { words, confirmed };

  const pageLabel = useMemo(
    () => t('form.page').replace('{n}', (8).toLocaleString(locale)).replace('{total}', TOTAL_PAGES.toLocaleString(locale)),
    [locale, t],
  );

  const handleNext = () => {
    const nextErrors = validatePage8(form);
    setErrors(nextErrors);
    if (nextErrors.length === 0) onNext(form);
  };

  return (
    <main className="gw-main gw-form-main">
      <section className="gw-card gw-form-card" aria-labelledby="gw-form-title">
        <div className="gw-form-head">
          <button type="button" className="gw-btn" onClick={onBack}>
            <span aria-hidden="true">{locale === 'fa' ? '→' : '←'}</span> {t('form.back')}
          </button>
        </div>
        <div className="gw-form-heading">
          <h1 id="gw-form-title" className="gw-form-title">{t('form.page8.title')}</h1>
          <p className="gw-hint">{t('form.page8.hint')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div className="gw-progress" role="progressbar" aria-valuemin={1} aria-valuemax={TOTAL_PAGES} aria-valuenow={8} aria-label={pageLabel}>
            <div className="gw-progress-bar" style={{ width: `${(8 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <div className="gw-field">
          <span className="gw-field-label">{t('form.page8.words')}</span>
          <ol>
            {words.map((w) => (
              <li key={w.index} dir="ltr">
                {w.index}. {w.word}
              </li>
            ))}
          </ol>
        </div>

        <div className="gw-field">
          <button type="button" className="gw-btn" onClick={() => setShowForgot(true)}>
            {t('form.page8.forgot')}
          </button>
          {showForgot ? <p className="gw-notice" role="status">{t('form.page8.forgotMessage')}</p> : null}
        </div>

        <div className="gw-field">
          <label>
            <input
              type="checkbox"
              checked={confirmed}
              onChange={(e) => setConfirmed(e.target.checked)}
            />{' '}
            {t('form.page8.confirmed')}
          </label>
          {errors.includes('confirmed') ? <p className="gw-error" role="alert">{t('form.page8.confirmed')}</p> : null}
        </div>

        <div className="gw-form-actions">
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext}>
            {t('form.next')}
          </button>
        </div>
      </section>
    </main>
  );
}
