import { useEffect, useMemo, useRef, useState } from 'react';
import jsQR from 'jsqr';
import { useI18n } from '../i18n/I18nProvider';
import {
  EMPTY_PAGE6,
  validatePage6,
  type Page6Form,
} from './validation';
import {
  caretAfterDigits,
  extractCardCandidates,
  extractCardFromQr,
  formatCardDigits,
  formatCardInput,
  maskCardDigits,
  normalizeCardDigits,
  passesLuhn,
  MAX_CARD_DIGITS,
} from './card';

const TOTAL_PAGES = 9;

function formatMessage(template: string, values: Record<string, string>): string {
  return template.replace(/\{(\w+)\}/g, (match, name: string) => values[name] ?? match);
}

interface Props {
  onBack: () => void;
  initialValue?: Page6Form;
  onNext?: (form: Page6Form) => void;
  onChange?: (form: Page6Form) => void;
}

type TesseractWorker = {
  recognize: (image: HTMLCanvasElement | string) => Promise<{ data: { text: string } }>;
  terminate: () => Promise<void>;
};

function assetUrl(path: string): string {
  return new URL(path, document.baseURI).href;
}

export default function RegistrationPage6({ onBack, initialValue, onNext, onChange }: Props) {
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page6Form>(initialValue ?? EMPTY_PAGE6);
  const [editing, setEditing] = useState(() => !(initialValue?.cardNumber));
  const [validated, setValidated] = useState(false);
  const [cameraOpen, setCameraOpen] = useState(false);
  const [cameraMode, setCameraMode] = useState<'qr' | 'ocr'>('qr');
  const [cameraError, setCameraError] = useState(false);
  const [status, setStatus] = useState<string | null>(null);
  const [ocrCandidates, setOcrCandidates] = useState<string[]>([]);
  const [ocrTexts, setOcrTexts] = useState<string[]>([]);
  const [busy, setBusy] = useState(false);
  const [saved, setSaved] = useState(() => Boolean(initialValue?.cardNumber));

  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const inputRef = useRef<HTMLInputElement | null>(null);
  const pendingCaretDigits = useRef<number | null>(null);
  const workerRef = useRef<TesseractWorker | null>(null);
  const onChangeRef = useRef(onChange);
  useEffect(() => {
    onChangeRef.current = onChange;
  }, [onChange]);

  useEffect(() => {
    onChangeRef.current?.(form);
  }, [form]);

  useEffect(() => {
    if (pendingCaretDigits.current !== null && inputRef.current) {
      const formatted = formatCardDigits(form.cardNumber);
      const pos = caretAfterDigits(formatted, pendingCaretDigits.current);
      inputRef.current.setSelectionRange(pos, pos);
      pendingCaretDigits.current = null;
    }
  }, [form.cardNumber]);

  useEffect(() => {
    return () => {
      streamRef.current?.getTracks().forEach((track) => track.stop());
      void workerRef.current?.terminate();
      workerRef.current = null;
    };
  }, []);

  const pageLabel = useMemo(
    () =>
      formatMessage(t('form.page'), {
        n: (6).toLocaleString(locale),
        total: TOTAL_PAGES.toLocaleString(locale),
      }),
    [locale, t],
  );

  const stopCamera = () => {
    streamRef.current?.getTracks().forEach((track) => track.stop());
    streamRef.current = null;
    setCameraOpen(false);
  };

  const openCamera = async (mode: 'qr' | 'ocr') => {
    setCameraMode(mode);
    setCameraError(false);
    setStatus(null);
    setOcrCandidates([]);
    setOcrTexts([]);
    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: 'environment' },
        audio: false,
      });
      streamRef.current = stream;
      setCameraOpen(true);
      requestAnimationFrame(() => {
        if (videoRef.current) {
          videoRef.current.srcObject = stream;
          void videoRef.current.play().catch(() => undefined);
        }
      });
    } catch {
      setCameraError(true);
      setCameraOpen(false);
    }
  };

  const setCardNumber = (digits: string) => {
    const clean = normalizeCardDigits(digits);
    setForm({ cardNumber: clean });
    setValidated(false);
    setSaved(false);
  };

  const runQrScan = (canvas: HTMLCanvasElement) => {
    const ctx = canvas.getContext('2d');
    if (!ctx) return false;
    const img = ctx.getImageData(0, 0, canvas.width, canvas.height);
    const decoded = jsQR(img.data, img.width, img.height);
    if (!decoded || !decoded.data) return false;
    const number = extractCardFromQr(decoded.data);
    if (!number) {
      setStatus(t('form.page6.qrNotFound'));
      return false;
    }
    setCardNumber(number);
    setEditing(false);
    setSaved(true);
    stopCamera();
    return true;
  };

  const runOcr = async (canvas: HTMLCanvasElement) => {
    setBusy(true);
    setStatus(t('form.page6.ocrWorking'));
    setOcrCandidates([]);
    setOcrTexts([]);
    try {
      const { createWorker } = (await import('tesseract.js')) as unknown as {
        createWorker: (
          lang: string,
          oem: number,
          options: Record<string, unknown>,
        ) => Promise<TesseractWorker>;
      };
      let worker = workerRef.current;
      if (!worker) {
        worker = await createWorker('eng', 1, {
          workerPath: assetUrl('tesseract/worker.min.js'),
          corePath: assetUrl('tesseract/'),
          langPath: assetUrl('tessdata'),
        });
        workerRef.current = worker;
      }
      const result = await worker.recognize(canvas);
      const lines = result.data.text
        .split(/\r?\n/)
        .map((line: string) => line.trim())
        .filter((line: string) => line.length > 0);
      const candidates = extractCardCandidates(result.data.text);
      setOcrTexts(lines);
      setOcrCandidates(candidates);
      if (candidates.length === 0) setStatus(t('form.page6.ocrNoNumber'));
      else setStatus(t('form.page6.ocrTexts'));
    } catch {
      setStatus(t('form.page6.ocrFailed'));
    } finally {
      setBusy(false);
    }
  };

  const capture = () => {
    const video = videoRef.current;
    const canvas = canvasRef.current;
    if (!video || !canvas) return;
    const w = video.videoWidth;
    const h = video.videoHeight;
    if (!w || !h) return;
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    ctx.drawImage(video, 0, 0, w, h);
    if (cameraMode === 'qr') {
      const done = runQrScan(canvas);
      if (!done) return;
    } else {
      void runOcr(canvas);
    }
  };

  const pickCandidate = (digits: string) => {
    setCardNumber(digits);
    setEditing(false);
    setSaved(true);
    setOcrCandidates([]);
    setStatus(t('form.page6.saved'));
    stopCamera();
  };

  const handleBack = () => {
    stopCamera();
    onBack();
  };

  const handleNext = () => {
    const nextErrors = validatePage6(form);
    const ok = nextErrors.length === 0;
    setValidated(ok);
    if (!ok) return;
    if (form.cardNumber) {
      setEditing(false);
      setSaved(true);
    }
    onNext?.(form);
  };

  const luhnFails = form.cardNumber !== '' && !passesLuhn(form.cardNumber);
  const invalid = validatePage6(form).includes('cardNumber');

  return (
    <main className="gw-main gw-form-main">
      <section className="gw-card gw-form-card" aria-labelledby="gw-form-title">
        <div className="gw-form-head">
          <button type="button" className="gw-btn" onClick={handleBack}>
            <span aria-hidden="true">{locale === 'fa' ? '→' : '←'}</span> {t('form.back')}
          </button>
        </div>

        <div className="gw-form-heading">
          <h1 id="gw-form-title" className="gw-form-title">
            {t('form.page6.title')}
          </h1>
          <p className="gw-form-meta">{t('form.estimatedTime')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div
            className="gw-progress"
            role="progressbar"
            aria-valuemin={1}
            aria-valuemax={TOTAL_PAGES}
            aria-valuenow={6}
            aria-label={pageLabel}
          >
            <div className="gw-progress-bar" style={{ width: `${(6 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <p className="gw-hint">{t('form.page6.hint')}</p>
        <p className="gw-hint">{t('form.page6.noSecret')}</p>

        {form.cardNumber && !editing ? (
          <div className="gw-field">
            <span className="gw-field-label">{t('form.page6.cardNumber')}</span>
            <p className="gw-card-masked" dir="ltr">
              {maskCardDigits(form.cardNumber)}
            </p>
            {saved ? <p className="gw-notice" role="status">{t('form.page6.saved')}</p> : null}
            <div className="gw-form-actions">
              <button
                type="button"
                className="gw-btn"
                onClick={() => {
                  setEditing(true);
                  setValidated(false);
                }}
              >
                {t('form.page6.editCard')}
              </button>
              <button
                type="button"
                className="gw-btn"
                onClick={() => {
                  setForm({ cardNumber: '' });
                  setEditing(true);
                  setSaved(false);
                  setValidated(false);
                }}
              >
                {t('form.page6.deleteCard')}
              </button>
            </div>
          </div>
        ) : (
          <div className="gw-field">
            <label className="gw-field-label" htmlFor="gw-card-number">
              {t('form.page6.cardNumber')}
            </label>
            <input
              id="gw-card-number"
              ref={inputRef}
              className="gw-input gw-card-input"
              type="text"
              inputMode="numeric"
              autoComplete="off"
              dir="ltr"
              value={formatCardDigits(form.cardNumber)}
              placeholder={t('form.page6.cardNumber.placeholder')}
              maxLength={MAX_CARD_DIGITS + 5}
              onChange={(event) => {
                const raw = event.target.value;
                const caret = event.target.selectionStart ?? raw.length;
                const result = formatCardInput(raw, caret);
                pendingCaretDigits.current = result.caretDigitCount;
                setCardNumber(result.digits);
              }}
            />
            {invalid ? <p className="gw-error" role="alert">{t('form.page6.cardNumber.error')}</p> : null}
            {luhnFails && (editing || validated) && !invalid ? (
              <p className="gw-hint" role="status">{t('form.page6.luhnWarning')}</p>
            ) : null}

            <div className="gw-form-actions" style={{ flexWrap: 'wrap' }}>
              <button
                type="button"
                className="gw-btn"
                disabled={busy}
                onClick={() => void openCamera('qr')}
              >
                {t('form.page6.scanQr')}
              </button>
              <button
                type="button"
                className="gw-btn"
                disabled={busy}
                onClick={() => void openCamera('ocr')}
              >
                {t('form.page6.scanOcr')}
              </button>
            </div>
          </div>
        )}

        {cameraError ? <p className="gw-error" role="alert">{t('form.page6.cameraError')}</p> : null}

        {cameraOpen ? (
          <div className="gw-field gw-card-scan">
            <video ref={videoRef} className="gw-card-video" playsInline muted />
            <canvas ref={canvasRef} style={{ display: 'none' }} />
            <div className="gw-form-actions">
              <button type="button" className="gw-btn gw-btn-primary" disabled={busy} onClick={capture}>
                {t('form.page6.capture')}
              </button>
              <button type="button" className="gw-btn" onClick={stopCamera}>
                {t('form.page6.closeCamera')}
              </button>
            </div>
          </div>
        ) : (
          <canvas ref={canvasRef} style={{ display: 'none' }} />
        )}

        {status ? <p className="gw-notice" role="status">{status}</p> : null}

        {ocrTexts.length > 0 || ocrCandidates.length > 0 ? (
          <div className="gw-field">
            {ocrTexts.length > 0 ? (
              <ul className="gw-card-ocr-texts" dir="ltr">
                {ocrTexts.slice(0, 12).map((line, i) => (
                  <li key={`${i}-${line}`}>{line}</li>
                ))}
              </ul>
            ) : null}
            {ocrCandidates.length > 0 ? (
              <div className="gw-form-actions" style={{ flexWrap: 'wrap' }}>
                {ocrCandidates.map((digits) => (
                  <button
                    key={digits}
                    type="button"
                    className="gw-btn"
                    onClick={() => pickCandidate(digits)}
                  >
                    <span dir="ltr">{formatCardDigits(digits)}</span>
                  </button>
                ))}
              </div>
            ) : null}
          </div>
        ) : null}

        <div className="gw-form-actions">
          {validated ? <p className="gw-notice" role="status">{t('form.page6.page6Valid')}</p> : <span />}
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleNext}>
            {t('form.next')}
          </button>
        </div>
      </section>
    </main>
  );
}
