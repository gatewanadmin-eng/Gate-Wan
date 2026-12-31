import { useRef, useState, type ReactNode } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import {
  EMPTY_PAGE2,
  isUnder18,
  validatePage2,
  type Page2Document,
  type Page2DocumentKind,
  type Page2ErrorKey,
  type Page2Form,
} from './validation';
import {
  formatGregorianInput,
  formatJalaliInput,
  gregorianToJalali,
  jalaliDaysInMonth,
  jalaliMonthName,
  jalaliToGregorian,
  parseGregorianInput,
  persianWeekdayOffset,
} from './date';

const TOTAL_PAGES = 9;
const ERROR_KEYS: Record<Page2ErrorKey, MessageKey> = {
  firstName: 'form.page2.firstName.error',
  lastName: 'form.page2.lastName.error',
  fatherName: 'form.page2.fatherName.error',
  birthDate: 'form.page2.birthDate.error',
  document: 'form.page2.document.error',
  referenceFace: 'form.page2.reference.error',
  guardianConsent: 'form.page2.guardianConsent.error',
};

const DOCUMENT_KINDS: Page2DocumentKind[] = ['id', 'passport', 'car', 'property', 'other'];

function formatMessage(template: string, values: Record<string, string>): string {
  return template.replace(/\{(\w+)\}/g, (match, name: string) => values[name] ?? match);
}

interface Props {
  onBack: () => void;
  onNext?: (form: Page2Form) => void;
  initialValue?: Page2Form;
  country?: string | null;
}

async function hasImageMagic(file: File): Promise<boolean> {
  const buffer = await file.arrayBuffer();
  const bytes = new Uint8Array(buffer.slice(0, 12));
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return true;
  if (bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) return true;
  if (bytes[0] === 0x47 && bytes[1] === 0x49 && bytes[2] === 0x46) return true;
  if (
    bytes[0] === 0x52 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x46 &&
    bytes[8] === 0x57 &&
    bytes[9] === 0x45 &&
    bytes[10] === 0x42 &&
    bytes[11] === 0x50
  ) {
    return true;
  }
  return false;
}

async function stripMetadata(file: File): Promise<string> {
  try {
    const url = URL.createObjectURL(file);
    const image = await new Promise<HTMLImageElement>((resolve, reject) => {
      const img = new Image();
      img.onload = () => resolve(img);
      img.onerror = () => reject(new Error('image load failed'));
      img.src = url;
    });
    const canvas = document.createElement('canvas');
    canvas.width = image.naturalWidth || image.width;
    canvas.height = image.naturalHeight || image.height;
    const context = canvas.getContext('2d');
    context?.drawImage(image, 0, 0);
    URL.revokeObjectURL(url);
    return canvas.toDataURL('image/jpeg', 0.9);
  } catch {
    return await new Promise<string>((resolve) => {
      const reader = new FileReader();
      reader.onload = () => resolve(String(reader.result ?? ''));
      reader.readAsDataURL(file);
    });
  }
}

export default function RegistrationPage2({ onBack, onNext, initialValue }: Props) {
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page2Form>(initialValue ?? EMPTY_PAGE2);
  const [errors, setErrors] = useState<Page2ErrorKey[]>([]);
  const [validated, setValidated] = useState(false);
  const [fileError, setFileError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [gregorianText, setGregorianText] = useState(initialValue?.birthDate ?? '');
  const [solarText, setSolarText] = useState(
    initialValue?.birthDate ? gregorianToJalali(initialValue.birthDate) ?? '' : '',
  );
  const [calendarOpen, setCalendarOpen] = useState(false);
  const [calendarTab, setCalendarTab] = useState<'gregorian' | 'solar'>('gregorian');
  const [viewYear, setViewYear] = useState(() => new Date().getUTCFullYear());
  const [viewMonth, setViewMonth] = useState(() => new Date().getUTCMonth() + 1);

  const under18 = isUnder18(form.birthDate);

  const weekdayLabels = (() => {
    const formatter = new Intl.DateTimeFormat(locale === 'fa' ? 'fa-IR' : 'en-US', { weekday: 'short' });
    const base = new Date(Date.UTC(2023, 0, 1));
    return Array.from({ length: 7 }, (_, index) =>
      formatter.format(new Date(base.getTime() + index * 86400000)),
    );
  })();

  const openCalendar = (tab: 'gregorian' | 'solar') => {
    setCalendarTab(tab);
    if (form.birthDate) {
      if (tab === 'gregorian') {
        const birthParts = form.birthDate.split('-').map(Number);
        setViewYear(birthParts[0] ?? new Date().getUTCFullYear());
        setViewMonth(birthParts[1] ?? 1);
      } else {
        const jalali = gregorianToJalali(form.birthDate);
        if (jalali) {
          const jalaliParts = jalali.split('/').map(Number);
          setViewYear(jalaliParts[0] ?? new Date().getUTCFullYear());
          setViewMonth(jalaliParts[1] ?? 1);
        }
      }
    } else {
      const now = new Date();
      if (tab === 'gregorian') {
        setViewYear(now.getUTCFullYear());
        setViewMonth(now.getUTCMonth() + 1);
      } else {
        const jalali = gregorianToJalali(now.toISOString().slice(0, 10));
        if (jalali) {
          const jalaliParts = jalali.split('/').map(Number);
          setViewYear(jalaliParts[0] ?? new Date().getUTCFullYear());
          setViewMonth(jalaliParts[1] ?? 1);
        }
      }
    }
    setCalendarOpen(true);
  };

  const shiftCalendarMonth = (delta: number) => {
    setViewMonth((previousMonth) => {
      let month = previousMonth + delta;
      let year = viewYear;
      while (month > 12) {
        month -= 12;
        year += 1;
      }
      while (month < 1) {
        month += 12;
        year -= 1;
      }
      setViewYear(year);
      return month;
    });
  };

  const applyGregorianDate = (iso: string) => {
    setGregorianText(iso);
    const jalali = gregorianToJalali(iso);
    if (jalali) setSolarText(jalali);
    setField('birthDate', iso);
  };

  const pageLabel = formatMessage(t('form.page'), {
    n: (2).toLocaleString(locale),
    total: TOTAL_PAGES.toLocaleString(locale),
  });

  const setField = <K extends keyof Page2Form>(key: K, value: Page2Form[K]) => {
    setForm((prev) => ({ ...prev, [key]: value }));
    setValidated(false);
  };

  const addFiles = async (files: FileList | null) => {
    if (!files || files.length === 0) return;
    setBusy(true);
    setFileError(null);
    const nextDocuments = [...form.documents];
    try {
      for (const file of Array.from(files)) {
        if (nextDocuments.length >= 20) {
          setFileError(t('form.page2.document.countError'));
          break;
        }
        if (file.size > 10 * 1024 * 1024) {
          setFileError(t('form.page2.document.sizeError'));
          continue;
        }
        if (!file.type.startsWith('image/')) {
          setFileError(t('form.page2.document.typeError'));
          continue;
        }
        const magicOk = await hasImageMagic(file);
        if (!magicOk) {
          setFileError(t('form.page2.document.typeError'));
          continue;
        }
        const previewUrl = await stripMetadata(file);
        nextDocuments.push({
          id: crypto.randomUUID(),
          kind: 'id',
          label: '',
          fileName: file.name,
          size: file.size,
          previewUrl,
          isReferenceFace: nextDocuments.length === 0,
        });
      }
      setForm((prev) => ({ ...prev, documents: nextDocuments }));
      setValidated(false);
    } finally {
      setBusy(false);
      if (fileInputRef.current) fileInputRef.current.value = '';
    }
  };

  const updateDocument = (id: string, patch: Partial<Page2Document>) => {
    setForm((prev) => ({
      ...prev,
      documents: prev.documents.map((doc) => (doc.id === id ? { ...doc, ...patch } : doc)),
    }));
    setValidated(false);
  };

  const removeDocument = (id: string) => {
    setForm((prev) => {
      const documents = prev.documents.filter((doc) => doc.id !== id);
      if (documents.length > 0 && !documents.some((doc) => doc.isReferenceFace)) {
        const first = documents[0];
        if (first) documents[0] = { ...first, isReferenceFace: true };
      }
      return { ...prev, documents };
    });
    setValidated(false);
  };

  const setReferenceFace = (id: string) => {
    setForm((prev) => ({
      ...prev,
      documents: prev.documents.map((doc) => ({ ...doc, isReferenceFace: doc.id === id })),
    }));
    setValidated(false);
  };

  const handleNext = () => {
    const nextErrors = validatePage2(form);
    setErrors(nextErrors);
    const ok = nextErrors.length === 0;
    setValidated(ok);
    if (ok) onNext?.(form);
  };

  const errorFor = (key: Page2ErrorKey): string | undefined =>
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
            aria-valuenow={2}
            aria-label={pageLabel}
          >
            <div className="gw-progress-bar" style={{ width: `${(2 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <p className="gw-hint">{t('form.page2.statement')}</p>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-first-name">
            {t('form.page2.firstName')}
          </label>
          <input
            id="gw-first-name"
            className="gw-input"
            type="text"
            value={form.firstName}
            onChange={(event) => setField('firstName', event.target.value)}
          />
          {errorFor('firstName') ? <p className="gw-error" role="alert">{errorFor('firstName')}</p> : null}
        </div>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-last-name">
            {t('form.page2.lastName')}
          </label>
          <input
            id="gw-last-name"
            className="gw-input"
            type="text"
            value={form.lastName}
            onChange={(event) => setField('lastName', event.target.value)}
          />
          {errorFor('lastName') ? <p className="gw-error" role="alert">{errorFor('lastName')}</p> : null}
        </div>

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-father-name">
            {t('form.page2.fatherName')}
          </label>
          <input
            id="gw-father-name"
            className="gw-input"
            type="text"
            value={form.fatherName}
            onChange={(event) => setField('fatherName', event.target.value)}
          />
          {errorFor('fatherName') ? <p className="gw-error" role="alert">{errorFor('fatherName')}</p> : null}
        </div>

        <div className="gw-field">
          <span className="gw-field-label">{t('form.page2.birthDate')}</span>
          <div className="gw-date-row">
            <div className="gw-date-input">
              <label className="gw-field-label" htmlFor="gw-birth-gregorian">
                {t('form.page2.birthDate.gregorian')}
              </label>
              <input
                id="gw-birth-gregorian"
                className="gw-input"
                type="text"
                inputMode="numeric"
                value={gregorianText}
                placeholder="YYYY-MM-DD"
                onChange={(event) => {
                  const value = formatGregorianInput(event.target.value);
                  setGregorianText(value);
                  const iso = parseGregorianInput(value);
                  if (iso) {
                    const jalali = gregorianToJalali(iso);
                    if (jalali) setSolarText(jalali);
                    setField('birthDate', iso);
                  } else if (!value.trim()) {
                    setSolarText('');
                    setField('birthDate', '');
                  }
                }}
              />
            </div>
            <div className="gw-date-input">
              <label className="gw-field-label" htmlFor="gw-birth-solar">
                {t('form.page2.birthDate.solar')}
              </label>
              <input
                id="gw-birth-solar"
                className="gw-input"
                type="text"
                inputMode="numeric"
                value={solarText}
                placeholder="YYYY/MM/DD"
                onChange={(event) => {
                  const value = formatJalaliInput(event.target.value);
                  setSolarText(value);
                  const iso = jalaliToGregorian(value);
                  if (iso) {
                    setGregorianText(iso);
                    setField('birthDate', iso);
                  } else if (!value.trim()) {
                    setGregorianText('');
                    setField('birthDate', '');
                  }
                }}
              />
            </div>
            <button
              type="button"
              className="gw-btn gw-date-calendar-button"
              onClick={() => openCalendar('gregorian')}
              aria-label={t('form.page2.birthDate.calendar')}
            >
              📅
            </button>
          </div>
          {errorFor('birthDate') ? <p className="gw-error" role="alert">{errorFor('birthDate')}</p> : null}
          {under18 ? <p className="gw-hint">{t('form.page2.under18')}</p> : null}
        </div>

        <div className="gw-field">
          <span className="gw-field-label">{t('form.page2.documents')}</span>
          <p className="gw-hint">{t('form.page2.documents.hint')}</p>
          <label className="gw-upload-zone">
            <input
              ref={fileInputRef}
              type="file"
              accept="image/*"
              multiple
              className="gw-visually-hidden"
              onChange={(event) => void addFiles(event.target.files)}
            />
            <span className="gw-upload-icon" aria-hidden="true">🖼️</span>
            <span className="gw-upload-title">{t('form.page2.addImages')}</span>
            <span className="gw-upload-hint">{t('form.page2.documents.hint')}</span>
          </label>
          {fileError ? <p className="gw-error" role="alert">{fileError}</p> : null}
          {errorFor('document') ? <p className="gw-error" role="alert">{errorFor('document')}</p> : null}
          {errorFor('referenceFace') ? <p className="gw-error" role="alert">{errorFor('referenceFace')}</p> : null}

          {form.documents.map((doc) => (
            <div key={doc.id} className="gw-card" style={{ padding: 12 }}>
              <img src={doc.previewUrl} alt={doc.fileName} style={{ width: 120, height: 120, objectFit: 'contain', borderRadius: 8, border: '1px dashed var(--gw-border)', background: 'var(--gw-surface-strong)', padding: 6 }} />
              <div className="gw-field">
                <label className="gw-field-label">{t('form.page2.document.kind')}</label>
                <select
                  className="gw-input"
                  value={doc.kind}
                  onChange={(event) => updateDocument(doc.id, { kind: event.target.value as Page2DocumentKind })}
                >
                  {DOCUMENT_KINDS.map((kind) => (
                    <option key={kind} value={kind}>
                      {t(`form.page2.document.${kind}` as MessageKey)}
                    </option>
                  ))}
                </select>
              </div>
              <div className="gw-field">
                <label className="gw-field-label">{t('form.page2.document.label')}</label>
                <input
                  className="gw-input"
                  type="text"
                  value={doc.label}
                  onChange={(event) => updateDocument(doc.id, { label: event.target.value })}
                />
              </div>
              <label>
                <input
                  type="radio"
                  name="reference-face"
                  checked={doc.isReferenceFace}
                  onChange={() => setReferenceFace(doc.id)}
                />{' '}
                {t('form.page2.document.reference')}
              </label>
              <button type="button" className="gw-btn" onClick={() => removeDocument(doc.id)}>
                {t('form.page2.document.remove')}
              </button>
            </div>
          ))}
        </div>

        {under18 ? (
          <div className="gw-field">
            <label>
              <input
                type="checkbox"
                checked={form.guardianConsent}
                onChange={(event) => setField('guardianConsent', event.target.checked)}
              />{' '}
              {t('form.page2.guardianConsent')}
            </label>
            {errorFor('guardianConsent') ? (
              <p className="gw-error" role="alert">{errorFor('guardianConsent')}</p>
            ) : null}
          </div>
        ) : null}

        {calendarOpen ? (
          <div className="gw-modal-backdrop" role="dialog" aria-modal="true">
            <div className="gw-modal">
              <div className="gw-modal-head">
                <h2>{t('form.page2.birthDate.calendar')}</h2>
                <button type="button" className="gw-icon-btn" onClick={() => setCalendarOpen(false)} aria-label={t('language.close')}>
                  ×
                </button>
              </div>
              <div className="gw-segmented" role="tablist">
                <button
                  type="button"
                  className={`gw-chip ${calendarTab === 'gregorian' ? 'is-active' : ''}`}
                  onClick={() => {
                    if (calendarTab !== 'gregorian') {
                      const iso = jalaliToGregorian(`${viewYear}/${String(viewMonth).padStart(2, '0')}/01`);
                      if (iso) {
                        const parts = iso.split('-').map(Number);
                        setViewYear(parts[0] ?? viewYear);
                        setViewMonth(parts[1] ?? viewMonth);
                      }
                    }
                    setCalendarTab('gregorian');
                  }}
                >
                  {t('form.page2.birthDate.gregorian')}
                </button>
                <button
                  type="button"
                  className={`gw-chip ${calendarTab === 'solar' ? 'is-active' : ''}`}
                  onClick={() => {
                    if (calendarTab !== 'solar') {
                      const iso = `${viewYear}-${String(viewMonth).padStart(2, '0')}-01`;
                      const jalali = gregorianToJalali(iso);
                      if (jalali) {
                        const parts = jalali.split('/').map(Number);
                        setViewYear(parts[0] ?? viewYear);
                        setViewMonth(parts[1] ?? viewMonth);
                      }
                    }
                    setCalendarTab('solar');
                  }}
                >
                  {t('form.page2.birthDate.solar')}
                </button>
              </div>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, flexWrap: 'wrap' }}>
                <button type="button" className="gw-btn" onClick={() => shiftCalendarMonth(-1)} aria-label="previous month">
                  ‹
                </button>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <select
                    className="gw-input"
                    value={viewMonth}
                    onChange={(event) => setViewMonth(Number(event.target.value))}
                    aria-label={t('form.page2.birthDate')}
                  >
                    {Array.from({ length: 12 }, (_, index) => {
                      const monthNumber = index + 1;
                      const label =
                        calendarTab === 'gregorian'
                          ? new Intl.DateTimeFormat(locale === 'fa' ? 'fa-IR-u-ca-gregory' : 'en-US', {
                              month: 'long',
                              timeZone: 'UTC',
                            }).format(new Date(Date.UTC(2023, index, 1)))
                          : jalaliMonthName(viewYear, monthNumber, locale);
                      return (
                        <option key={monthNumber} value={monthNumber}>
                          {label}
                        </option>
                      );
                    })}
                  </select>
                  <input
                    className="gw-input"
                    type="number"
                    value={viewYear}
                    onChange={(event) => setViewYear(Number(event.target.value) || viewYear)}
                    style={{ width: 96 }}
                    aria-label="year"
                  />
                </div>
                <button type="button" className="gw-btn" onClick={() => shiftCalendarMonth(1)} aria-label="next month">
                  ›
                </button>
              </div>
              <div className="gw-calendar-grid">
                {weekdayLabels.map((label) => (
                  <span key={label} style={{ textAlign: 'center', fontWeight: 700, color: 'var(--gw-text-muted)', fontSize: '0.85rem' }}>
                    {label}
                  </span>
                ))}
                {(() => {
                  const offset =
                    calendarTab === 'gregorian'
                      ? new Date(Date.UTC(viewYear, viewMonth - 1, 1)).getUTCDay()
                      : persianWeekdayOffset(viewYear, viewMonth);
                  const days =
                    calendarTab === 'gregorian'
                      ? new Date(Date.UTC(viewYear, viewMonth, 0)).getUTCDate()
                      : jalaliDaysInMonth(viewYear, viewMonth);
                  const cells: ReactNode[] = [];
                  for (let i = 0; i < offset; i += 1) {
                    cells.push(<span key={`blank-${i}`} className="gw-calendar-blank" />);
                  }
                  for (let day = 1; day <= days; day += 1) {
                    const solarValue = `${viewYear}/${String(viewMonth).padStart(2, '0')}/${String(day).padStart(2, '0')}`;
                    const gregorianValue =
                      calendarTab === 'gregorian'
                        ? `${viewYear}-${String(viewMonth).padStart(2, '0')}-${String(day).padStart(2, '0')}`
                        : jalaliToGregorian(solarValue);
                    const selectedValue = calendarTab === 'gregorian' ? gregorianText : solarText;
                    const candidateValue = calendarTab === 'gregorian' ? gregorianValue : solarValue;
                    cells.push(
                      <button
                        key={day}
                        type="button"
                        className={`gw-calendar-cell ${selectedValue === candidateValue ? 'is-selected' : ''}`}
                        onClick={() => {
                          if (gregorianValue) applyGregorianDate(gregorianValue);
                          if (calendarTab === 'solar') setSolarText(solarValue);
                          setCalendarOpen(false);
                        }}
                      >
                        {day.toLocaleString(locale)}
                      </button>,
                    );
                  }
                  return cells;
                })()}
              </div>
            </div>
          </div>
        ) : null}

        <div className="gw-form-actions">
          {validated ? <p className="gw-notice" role="status">{t('form.page2Valid')}</p> : <span />}
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext} disabled={busy}>
            {t('form.next')}
          </button>
        </div>
      </section>
    </main>
  );
}