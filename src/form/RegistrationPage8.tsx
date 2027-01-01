import { useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import {
  validatePage8,
  type Page8ErrorKey,
  type Page8Form,
} from './validation';

const TOTAL_PAGES = 9;

interface Props {
  onBack: () => void;
  initialValue?: Page8Form;
  phrase: string;
  onForgot: () => void;
  onNext: (form: Page8Form) => void;
}

export default function RegistrationPage8({ onBack, initialValue, phrase, onForgot, onNext }: Props) {
  const { t, locale } = useI18n();
  const list = phrase.trim().split(/\s+/);

  const [indices] = useState<number[]>(() => {
    if (initialValue && initialValue.indices.length > 0) return initialValue.indices;
    const picked: number[] = [];
    const used = new Set<number>();
    while (picked.length < 5 && picked.length < list.length) {
      const idx = Math.floor(Math.random() * list.length) + 1;
      if (used.has(idx)) continue;
      used.add(idx);
      picked.push(idx);
    }
    return picked;
  });

  const [answers, setAnswers] = useState<string[]>(() =>
    initialValue && initialValue.answers.length > 0 ? initialValue.answers : indices.map(() => ''),
  );
  const [errors, setErrors] = useState<Page8ErrorKey[]>([]);

  const form: Page8Form = { indices, answers };

  const pageLabel = useMemo(
    () => t('form.page').replace('{n}', (8).toLocaleString(locale)).replace('{total}', TOTAL_PAGES.toLocaleString(locale)),
    [locale, t],
  );

  const handleNext = () => {
    const nextErrors = validatePage8(form, phrase);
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
          {indices.map((idx, i) => (
            <div key={idx} className="gw-word-row">
              <span className="gw-word-index" dir="ltr">
                {idx}
              </span>
              <input
                className="gw-input"
                type="text"
                dir="ltr"
                autoCapitalize="none"
                autoCorrect="off"
                value={answers[i] ?? ''}
                onChange={(e) => {
                  const next = [...answers];
                  next[i] = e.target.value;
                  setAnswers(next);
                }}
              />
            </div>
          ))}
          {errors.includes('mismatch') ? <p className="gw-error" role="alert">{t('form.page8.mismatch')}</p> : null}
          {errors.includes('words') ? <p className="gw-error" role="alert">{t('form.page8.words')}</p> : null}
        </div>

        <div className="gw-field">
          <button type="button" className="gw-btn" onClick={onForgot}>
            {t('form.page8.forgot')}
          </button>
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
