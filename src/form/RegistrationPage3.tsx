import { useEffect, useRef, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';

const TOTAL_PAGES = 9;

interface Props {
  onBack: () => void;
  referenceFaceDataUrl: string | null;
  onNext: () => void;
}

const CHALLENGES = ['left', 'right', 'up', 'smile'] as const;
type Challenge = (typeof CHALLENGES)[number];

const LOCKOUT_KEY = 'gw_face_lockout';
const ATTEMPTS_KEY = 'gw_face_attempts';

type DownloadStatus = 'downloading' | 'done' | 'skipped';

interface DownloadEntry {
  status: DownloadStatus;
  percent: number;
  downloaded: number;
  total: number;
}

function CheckIcon() {
  return (
    <svg viewBox="0 0 16 16" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M3.2 8.4 6.6 11.6 12.8 4.6" />
    </svg>
  );
}

function CrossIcon() {
  return (
    <svg viewBox="0 0 16 16" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden="true">
      <path d="M4 4 12 12M12 4 4 12" />
    </svg>
  );
}

function tauri(): ((command: string, args?: Record<string, unknown>) => Promise<unknown>) | null {
  const tauriObj = (window as unknown as { __TAURI__?: { core?: { invoke?: unknown } } }).__TAURI__;
  const invoke = tauriObj?.core?.invoke;
  return typeof invoke === 'function' ? (invoke as (command: string, args?: Record<string, unknown>) => Promise<unknown>) : null;
}

export default function RegistrationPage3({ onBack, referenceFaceDataUrl, onNext }: Props) {
  const { t, locale } = useI18n();
  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const [cameraOn, setCameraOn] = useState(false);
  const [cameraStarting, setCameraStarting] = useState(false);
  const [cameraError, setCameraError] = useState(false);
  const [cameraPermission, setCameraPermission] = useState<'unknown' | 'granted' | 'denied' | 'prompt'>('unknown');
  const [challenges] = useState<Challenge[]>(() => {
    const shuffled = [...CHALLENGES].sort(() => Math.random() - 0.5);
    return shuffled.slice(0, 3);
  });
  const [step, setStep] = useState(0);
  const [frames, setFrames] = useState<string[]>([]);
  const [verifying, setVerifying] = useState(false);
  const [message, setMessage] = useState<string | null>(null);
  const [modelsPresent, setModelsPresent] = useState<boolean | null>(null);
  const [downloading, setDownloading] = useState(false);
  const [downloads, setDownloads] = useState<Record<string, DownloadEntry>>({});
  const [downloadCounts, setDownloadCounts] = useState<{ index: number; total: number } | null>(null);
  const [modelFiles, setModelFiles] = useState<Array<{ name: string; size: number; present: boolean; hash_ok: boolean }> | null>(null);
  const [lockoutUntil, setLockoutUntil] = useState<number>(() => {
    try {
      return Number(localStorage.getItem(LOCKOUT_KEY) ?? '0');
    } catch {
      return 0;
    }
  });

  const pageLabel = t('form.page').replace('{n}', (3).toLocaleString(locale)).replace('{total}', TOTAL_PAGES.toLocaleString(locale));

  const startCamera = async () => {
    if (cameraStarting || cameraOn) return;
    setCameraStarting(true);
    setCameraError(false);
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'user' } });
      streamRef.current = stream;
      setCameraOn(true);
      setCameraPermission('granted');
    } catch {
      setCameraError(true);
      setCameraPermission('denied');
    } finally {
      setCameraStarting(false);
    }
  };

  useEffect(() => {
    if (cameraOn && videoRef.current && streamRef.current) {
      videoRef.current.srcObject = streamRef.current;
    }
  }, [cameraOn]);

  useEffect(() => {
    return () => {
      streamRef.current?.getTracks().forEach((track) => track.stop());
      streamRef.current = null;
    };
  }, []);

  const checkModelFiles = async () => {
    const invoke = tauri();
    if (!invoke) return;
    try {
      const result = await invoke('face_models_list');
      setModelFiles(result as Array<{ name: string; size: number; present: boolean; hash_ok: boolean }>);
    } catch {
      setModelFiles(null);
    }
  };

  const checkModels = async () => {
    const invoke = tauri();
    if (!invoke) {
      setModelsPresent(true);
      return;
    }
    try {
      const present = await invoke('face_models_present');
      setModelsPresent(Boolean(present));
      if (present) await checkModelFiles();
    } catch {
      setModelsPresent(false);
    }
  };

  useEffect(() => {
    void Promise.resolve().then(() => checkModels());
  }, []);

  const capture = () => {
    const video = videoRef.current;
    if (!video) return;
    const canvas = document.createElement('canvas');
    canvas.width = video.videoWidth || 640;
    canvas.height = video.videoHeight || 480;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    ctx.drawImage(video, 0, 0, canvas.width, canvas.height);
    const dataUrl = canvas.toDataURL('image/jpeg', 0.9);
    const b64 = dataUrl.split(',')[1] ?? '';
    setFrames((prev) => [...prev, b64]);
    setStep((s) => s + 1);
  };

  const captureCurrentFrame = (): string => {
    const video = videoRef.current;
    if (!video) return '';
    const canvas = document.createElement('canvas');
    canvas.width = video.videoWidth || 640;
    canvas.height = video.videoHeight || 480;
    const ctx = canvas.getContext('2d');
    if (!ctx) return '';
    ctx.drawImage(video, 0, 0, canvas.width, canvas.height);
    const dataUrl = canvas.toDataURL('image/jpeg', 0.9);
    return dataUrl.split(',')[1] ?? '';
  };

  const downloadModels = async () => {
    const invoke = tauri();
    if (!invoke) return;
    setDownloading(true);
    setMessage(null);
    setDownloads({});
    setDownloadCounts(null);
    const tauriObj = (window as unknown as { __TAURI__?: { event?: { listen?: unknown } } }).__TAURI__;
    const listen = tauriObj?.event?.listen;
    let unlisten: (() => void) | null = null;
    if (typeof listen === 'function') {
      unlisten = (await (listen as (event: string, cb: (e: { payload: unknown }) => void) => Promise<() => void>)('face-model-progress', (e) => {
        const p = e.payload as {
          file: string;
          fileIndex?: number;
          totalFiles?: number;
          percent: number;
          downloaded: number;
          total: number;
          done: boolean;
          hashOk: boolean;
          status?: string;
        };
        if (typeof p.fileIndex === 'number' && typeof p.totalFiles === 'number') {
          setDownloadCounts({ index: p.fileIndex + 1, total: p.totalFiles });
        }
        const status: DownloadStatus =
          p.status === 'skipped' ? 'skipped' : p.status === 'done' || (p.done && p.hashOk) ? 'done' : 'downloading';
        setDownloads((prev) => {
          const old = prev[p.file];
          // Keep a finished file finished if a late progress event arrives.
          if (old && old.status !== 'downloading' && status === 'downloading') return prev;
          return {
            ...prev,
            [p.file]: { status, percent: p.percent, downloaded: p.downloaded, total: p.total },
          };
        });
      })) as () => void;
    }
    try {
      let succeeded = false;
      for (let attempt = 0; attempt < 2; attempt += 1) {
        try {
          await invoke('download_face_models');
          succeeded = true;
          break;
        } catch {
          if (attempt === 0) {
            setDownloadCounts(null);
            setDownloads({});
          }
        }
      }
      if (succeeded) {
        setModelsPresent(true);
        await checkModelFiles();
      } else {
        setMessage(t('form.page3.downloadFailedVpn'));
      }
    } finally {
      setDownloading(false);
      if (unlisten) unlisten();
    }
  };

  const verify = async () => {
    if (!referenceFaceDataUrl) {
      setMessage(t('form.page3.mismatch'));
      return;
    }
    if (Date.now() < lockoutUntil) {
      setMessage(t('form.page3.lockout'));
      return;
    }
    const invoke = tauri();
    if (!invoke) {
      setMessage(t('form.page3.mismatch'));
      return;
    }
    let refB64 = '';
    if (referenceFaceDataUrl) {
      if (referenceFaceDataUrl.startsWith('data:')) {
        refB64 = referenceFaceDataUrl.split(',')[1] ?? '';
      } else {
        try {
          const res = await fetch(referenceFaceDataUrl);
          const blob = await res.blob();
          refB64 = await new Promise<string>((resolve) => {
            const reader = new FileReader();
            reader.onload = () => resolve(String(reader.result).split(',')[1] ?? '');
            reader.readAsDataURL(blob);
          });
        } catch {
          refB64 = '';
        }
      }
    }
    const captured = captureCurrentFrame();
    const liveB64 = captured || (frames[frames.length - 1] ?? '');
    setVerifying(true);
    setMessage(null);
    try {
      const result = (await invoke('verify_face', { referenceB64: refB64, liveB64 })) as {
        matched: boolean;
        message: string;
      };
      if (result.matched) {
        try {
          localStorage.removeItem(ATTEMPTS_KEY);
          localStorage.removeItem(LOCKOUT_KEY);
        } catch {
          // ignore
        }
        setMessage(t('form.page3.success'));
        onNext();
      } else {
        let attempts = 0;
        try {
          attempts = Number(localStorage.getItem(ATTEMPTS_KEY) ?? '0') + 1;
          localStorage.setItem(ATTEMPTS_KEY, String(attempts));
        } catch {
          // ignore
        }
        if (attempts >= 5) {
          const until = Date.now() + 2 * 60 * 1000;
          try {
            localStorage.setItem(LOCKOUT_KEY, String(until));
          } catch {
            // ignore
          }
          setLockoutUntil(until);
          setMessage(t('form.page3.lockout'));
        } else {
          setMessage(result.message || t('form.page3.mismatch'));
        }
      }
    } catch (e) {
      setMessage(String(e));
    } finally {
      setVerifying(false);
    }
  };

  // eslint-disable-next-line react-hooks/purity
  const locked = Date.now() < lockoutUntil;
  const modelsAllOk = modelFiles ? modelFiles.length > 0 && modelFiles.every((f) => f.present && f.hash_ok) : false;
  const modelsReady = modelsPresent === true && modelsAllOk;
  const downloadEntries = Object.entries(downloads);
  const overallPercent = downloadEntries.length
    ? downloadEntries.reduce((sum, [, entry]) => sum + (entry.status === 'downloading' ? entry.percent : 100), 0) /
      downloadEntries.length
    : 0;
  const downloadLabel = (status: DownloadStatus): string =>
    status === 'skipped'
      ? t('form.page3.modelSkipped')
      : status === 'done'
        ? t('form.page3.modelDone')
        : t('form.page3.modelDownloading');

  return (
    <main className="gw-main gw-form-main">
      <section className="gw-card gw-form-card" aria-labelledby="gw-form-title">
        <div className="gw-form-head">
          <button type="button" className="gw-btn" onClick={onBack}>
            <span aria-hidden="true">{locale === 'fa' ? '→' : '←'}</span> {t('form.back')}
          </button>
        </div>
        <div className="gw-form-heading">
          <h1 id="gw-form-title" className="gw-form-title">{t('form.page3.title')}</h1>
          <p className="gw-hint">{t('form.page3.hint')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div className="gw-progress" role="progressbar" aria-valuemin={1} aria-valuemax={TOTAL_PAGES} aria-valuenow={3} aria-label={pageLabel}>
            <div className="gw-progress-bar" style={{ width: `${(3 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        <div className="gw-guide">
          <p className="gw-guide-title">{t('form.page3.guideTitle')}</p>
          <ol className="gw-guide-list">
            <li>{t('form.page3.step1')}</li>
            <li>{t('form.page3.step2')}</li>
            <li>{t('form.page3.step3')}</li>
            <li>{t('form.page3.step4')}</li>
          </ol>
        </div>

        {modelsPresent === false ? (
          <div className="gw-field">
            <button type="button" className="gw-btn gw-btn-primary" onClick={downloadModels} disabled={downloading}>
              {downloading ? t('form.page3.downloading') : t('form.page3.download')}
            </button>
          </div>
        ) : null}
        {modelsPresent === null ? (
          <p className="gw-hint" role="status">{t('common.loading')}</p>
        ) : null}
        {downloading || downloadEntries.length > 0 ? (
          <div className="gw-download" role="status" aria-live="polite">
            <div className="gw-download-head">
              <span className="gw-download-title">
                {downloading ? t('form.page3.downloading') : t('form.page3.downloadComplete')}
              </span>
              {downloadCounts ? (
                <span className="gw-download-count" dir="ltr">
                  {downloadCounts.index} / {downloadCounts.total}
                </span>
              ) : null}
            </div>
            <div
              className="gw-progress gw-download-progress"
              role="progressbar"
              aria-valuemin={0}
              aria-valuemax={100}
              aria-valuenow={Math.round(overallPercent)}
            >
              <div
                className="gw-progress-bar"
                style={{ width: `${Math.max(0, Math.min(100, overallPercent))}%` }}
              />
            </div>
            <ul className="gw-dl-list">
              {downloadEntries.map(([file, entry]) => (
                <li key={file} className={`gw-dl-item gw-dl-${entry.status}`}>
                  <span className="gw-dl-badge">
                    {entry.status === 'downloading' ? null : <CheckIcon />}
                    {downloadLabel(entry.status)}
                  </span>
                  <span className="gw-dl-name" dir="ltr">{file}</span>
                  <span className="gw-dl-meta" dir="ltr">
                    {entry.status === 'downloading'
                      ? `${entry.percent.toFixed(1)}%`
                      : `${(entry.downloaded / 1024).toFixed(1)} KB`}
                  </span>
                  {entry.status === 'downloading' ? (
                    <span className="gw-dl-bar" aria-hidden="true">
                      <span style={{ width: `${Math.max(0, Math.min(100, entry.percent))}%` }} />
                    </span>
                  ) : null}
                </li>
              ))}
            </ul>
          </div>
        ) : null}

        <div className="gw-field">
          <button type="button" className="gw-btn" onClick={checkModelFiles}>{t('form.page3.checkFiles')}</button>
          {modelFiles ? (
            <div className="gw-model-status" role="status">
              <p className={`gw-model-summary ${modelsAllOk ? 'gw-model-ok' : 'gw-model-bad'}`}>
                {modelsAllOk ? t('form.page3.allOk') : t('form.page3.someBad')}
              </p>
              <ul className="gw-model-list">
                {modelFiles.map((f) => {
                  const state = !f.present ? 'missing' : f.hash_ok ? 'ok' : 'bad';
                  return (
                    <li key={f.name} className={`gw-model-item gw-model-${state}`}>
                      <span className="gw-model-badge">
                        {state === 'ok' ? <CheckIcon /> : state === 'bad' ? <CrossIcon /> : null}
                        {state === 'ok'
                          ? t('form.page3.fileOk')
                          : state === 'bad'
                            ? t('form.page3.fileBad')
                            : t('form.page3.fileMissing')}
                      </span>
                      <span className="gw-model-name" dir="ltr">{f.name}</span>
                      <span className="gw-model-size">{(f.size / 1024).toFixed(1)} KB</span>
                    </li>
                  );
                })}
              </ul>
            </div>
          ) : null}
        </div>

        {locked ? <p className="gw-error" role="alert">{t('form.page3.lockout')}</p> : null}

        {modelsReady ? (
          <div className="gw-field">
            {cameraPermission === 'denied' ? (
              <p className="gw-error" role="alert">{t('form.page3.noCamera')}</p>
            ) : null}
            {cameraError ? <p className="gw-error" role="alert">{t('form.page3.noCamera')}</p> : null}
            {!cameraOn ? (
              <button
                type="button"
                className={`gw-btn gw-btn-primary gw-camera-start${cameraStarting ? ' gw-camera-starting' : ''}`}
                onClick={() => void startCamera()}
                disabled={cameraStarting}
              >
                {cameraStarting ? t('common.loading') : t('form.page3.startCamera')}
              </button>
            ) : null}
            {cameraOn ? (
              <div className="gw-camera-frame">
                <video ref={videoRef} autoPlay playsInline muted style={{ width: '100%', maxWidth: 320, borderRadius: 8 }} />
                <div className="gw-camera-mask" aria-hidden="true" />
                <div className="gw-camera-oval" aria-hidden="true" />
              </div>
            ) : null}
          </div>
        ) : null}

        {modelsReady && cameraOn && step < 3 ? (
          <div className="gw-field">
            <p className="gw-field-label">{t(`form.page3.challenge.${challenges[step] ?? 'left'}`)}</p>
            <button type="button" className="gw-btn gw-btn-primary" onClick={capture}>
              {t('form.page3.capture')}
            </button>
          </div>
        ) : null}

        {step >= 3 && modelsReady ? (
          <div className="gw-field">
            <button type="button" className="gw-btn gw-btn-primary" onClick={verify} disabled={verifying || locked}>
              {verifying ? t('common.loading') : t('form.page3.verify')}
            </button>
          </div>
        ) : null}

        {message ? <p className={message === t('form.page3.success') ? 'gw-notice' : 'gw-error'} role="status">{message}</p> : null}
      </section>
    </main>
  );
}
