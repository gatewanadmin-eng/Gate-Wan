import { useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { MessageKey } from '../i18n/messages';
import {
  EMPTY_PAGE7,
  validatePage7,
  type Page7ErrorKey,
  type Page7Form,
  type RecoveryMethod,
} from './validation';

const TOTAL_PAGES = 9;

function tauriInvoke(): ((command: string, args?: Record<string, unknown>) => Promise<unknown>) | null {
  const tauri = (window as unknown as { __TAURI__?: { core?: { invoke?: unknown } } }).__TAURI__;
  const invoke = tauri?.core?.invoke;
  return typeof invoke === 'function' ? (invoke as (command: string, args?: Record<string, unknown>) => Promise<unknown>) : null;
}

const SMALL_WORDS = [
  'abandon', 'ability', 'able', 'about', 'above', 'absent', 'absorb', 'abstract',
  'absurd', 'abuse', 'access', 'accident', 'account', 'accuse', 'achieve', 'acid',
  'acoustic', 'acquire', 'across', 'act', 'action', 'actor', 'actress', 'actual',
];

function jsFallbackBundle(): { privateKey: string; mnemonic: string; x25519Public: string; ed25519Public: string; mldsa65Public: string; mlkem768Public: string } {
  const words: string[] = [];
  const buf = new Uint32Array(24);
  crypto.getRandomValues(buf);
  for (let i = 0; i < 24; i++) words.push(SMALL_WORDS[(buf[i] ?? 0) % SMALL_WORDS.length]!);
  const hex = (n: number) => {
    const b = new Uint8Array(n);
    crypto.getRandomValues(b);
    return [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
  };
  const privateKey = hex(32);
  return {
    privateKey,
    mnemonic: words.join(' '),
    x25519Public: hex(32),
    ed25519Public: hex(32),
    mldsa65Public: hex(64),
    mlkem768Public: hex(1184),
  };
}

interface Props {
  onBack: () => void;
  initialValue?: Page7Form;
  notice?: string | null;
  onNext: (form: Page7Form) => void;
}

const ERROR_KEYS: Record<Page7ErrorKey, MessageKey> = {
  mnemonic: 'form.page7.mnemonic.error',
  recoveryMethod: 'form.page7.recoveryMethod.error',
};

export default function RegistrationPage7({ onBack, initialValue, notice, onNext }: Props) {
  const { t, locale } = useI18n();
  const [form, setForm] = useState<Page7Form>(initialValue ?? EMPTY_PAGE7);
  const [errors, setErrors] = useState<Page7ErrorKey[]>([]);
  const [generating, setGenerating] = useState(false);
  const [copied, setCopied] = useState(false);
  const [saved, setSaved] = useState(false);
  const [copiedPrivate, setCopiedPrivate] = useState(false);
  const [savedPrivate, setSavedPrivate] = useState(false);
  const [savedPath, setSavedPath] = useState<string | null>(null);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [copiedPublics, setCopiedPublics] = useState(false);
  const [savedPublics, setSavedPublics] = useState(false);

  const pageLabel = useMemo(
    () => t('form.page').replace('{n}', (7).toLocaleString(locale)).replace('{total}', TOTAL_PAGES.toLocaleString(locale)),
    [locale, t],
  );

  const handleGenerate = async () => {
    setGenerating(true);
    try {
      const invoke = tauriInvoke();
      let bundle: { privateKey: string; mnemonic: string; x25519Public: string; ed25519Public: string; mldsa65Public: string; mlkem768Public: string };
      if (invoke) {
        const result = await invoke('generate_registration_bundle');
        const r = result as Record<string, unknown>;
        bundle = {
          privateKey: String(r.private_key ?? r.privateKey ?? ''),
          mnemonic: String(r.mnemonic ?? ''),
          x25519Public: String(r.x25519_public ?? r.x25519Public ?? ''),
          ed25519Public: String(r.ed25519_public ?? r.ed25519Public ?? ''),
          mldsa65Public: String(r.mldsa65_public ?? r.mldsa65Public ?? ''),
          mlkem768Public: String(r.mlkem768_public ?? r.mlkem768Public ?? ''),
        };
      } else {
        bundle = jsFallbackBundle();
      }
      setForm((prev) => ({
        ...prev,
        privateKey: bundle.privateKey,
        mnemonic: bundle.mnemonic,
        x25519Public: bundle.x25519Public,
        ed25519Public: bundle.ed25519Public,
        mldsa65Public: bundle.mldsa65Public,
        mlkem768Public: bundle.mlkem768Public,
      }));
    } finally {
      setGenerating(false);
    }
  };

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(form.mnemonic);
      setCopied(true);
      setTimeout(() => {
        void navigator.clipboard.writeText('').catch(() => undefined);
        setCopied(false);
      }, 60000);
    } catch {
      setCopied(false);
    }
  };

  // Returns: a path on success, '' for a browser download (no Tauri), null when the user cancels.
  const saveText = async (content: string, filename: string): Promise<string | null> => {
    const invoke = tauriInvoke();
    if (invoke) {
      const selected = await invoke('plugin:dialog|save', {
        options: { defaultPath: filename, filters: [{ name: 'Text', extensions: ['txt'] }] },
      });
      if (selected === null || selected === undefined) return null;
      const path = String(selected);
      await invoke('save_text_file', { path, content });
      return path;
    }
    const blob = new Blob([content], { type: 'text/plain' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
    return '';
  };

  const handleCopyPrivate = async () => {
    try {
      await navigator.clipboard.writeText(form.privateKey);
      setCopiedPrivate(true);
      setTimeout(() => {
        void navigator.clipboard.writeText('').catch(() => undefined);
        setCopiedPrivate(false);
      }, 60000);
    } catch {
      setCopiedPrivate(false);
    }
  };

  const handleSavePrivate = async () => {
    setSaveError(null);
    try {
      const path = await saveText(form.privateKey, 'gatewan-private-key.txt');
      if (path === null) return;
      setSavedPrivate(true);
      setTimeout(() => setSavedPrivate(false), 4000);
    } catch {
      setSaveError(t('form.page7.saveError'));
    }
  };

  const handleSaveFile = async () => {
    const content = [
      form.mnemonic,
      '',
      `X25519: ${form.x25519Public}`,
      `Ed25519: ${form.ed25519Public}`,
      `ML-DSA-65: ${form.mldsa65Public}`,
      `ML-KEM-768: ${form.mlkem768Public}`,
    ].join('\n');
    setSaveError(null);
    try {
      const path = await saveText(content, 'gatewan-recovery.txt');
      if (path === null) return;
      setSavedPath(path || null);
      setSaved(true);
      setTimeout(() => setSaved(false), 4000);
    } catch {
      setSaveError(t('form.page7.saveError'));
    }
  };

  const publicsText = () =>
    [
      `X25519: ${form.x25519Public}`,
      `Ed25519: ${form.ed25519Public}`,
      `ML-DSA-65: ${form.mldsa65Public}`,
      `ML-KEM-768: ${form.mlkem768Public}`,
    ].join('\n');

  const handleCopyPublics = async () => {
    try {
      await navigator.clipboard.writeText(publicsText());
      setCopiedPublics(true);
      setTimeout(() => setCopiedPublics(false), 4000);
    } catch {
      setCopiedPublics(false);
    }
  };

  const handleSavePublics = async () => {
    setSaveError(null);
    try {
      const path = await saveText(publicsText(), 'gatewan-public-keys.txt');
      if (path === null) return;
      setSavedPublics(true);
      setTimeout(() => setSavedPublics(false), 4000);
    } catch {
      setSaveError(t('form.page7.saveError'));
    }
  };

  const compactKey = (value: string): string =>
    value.length <= 28 ? value : `${value.slice(0, 14)}…${value.slice(-14)}`;

  const handleNext = () => {
    const nextErrors = validatePage7(form);
    setErrors(nextErrors);
    if (nextErrors.length === 0) onNext(form);
  };

  const errorFor = (key: Page7ErrorKey): string | undefined =>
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
          <h1 id="gw-form-title" className="gw-form-title">{t('form.page7.title')}</h1>
          <p className="gw-form-meta">{t('form.page7.estimatedTime')}</p>
          <p className="gw-form-page">{pageLabel}</p>
          <div className="gw-progress" role="progressbar" aria-valuemin={1} aria-valuemax={TOTAL_PAGES} aria-valuenow={7} aria-label={pageLabel}>
            <div className="gw-progress-bar" style={{ width: `${(7 / TOTAL_PAGES) * 100}%` }} />
          </div>
        </div>

        {notice ? <p className="gw-notice gw-notice-sm" role="status">{notice}</p> : null}

        <div className="gw-field">
          <button type="button" className="gw-btn gw-btn-primary" onClick={handleGenerate} disabled={generating}>
            {generating ? t('form.page7.generating') : t('form.page7.generate')}
          </button>
        </div>

        {form.privateKey || form.mnemonic || form.x25519Public ? (
          <>
            {form.privateKey ? (
              <div className="gw-field">
                <span className="gw-field-label">{t('form.page7.privateKey')}</span>
                <p className="gw-hint">{t('form.page7.privateKey.hint')}</p>
                <div className="gw-card" style={{ padding: 12, wordBreak: 'break-word' }} dir="ltr">
                  {form.privateKey}
                </div>
                <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                  <button type="button" className="gw-btn" onClick={handleCopyPrivate}>{t('form.page7.copy')}</button>
                  <button type="button" className="gw-btn" onClick={handleSavePrivate}>{t('form.page7.saveFile')}</button>
                </div>
                {copiedPrivate ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.clipboardCleared')}</p> : null}
                {savedPrivate ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.saved')}</p> : null}
                {saveError ? <p className="gw-error" role="alert">{saveError}</p> : null}
              </div>
            ) : null}

            {form.mnemonic ? (
              <div className="gw-field">
                <span className="gw-field-label">{t('form.page7.mnemonic')}</span>
                <p className="gw-hint">{t('form.page7.mnemonic.hint')}</p>
                <div className="gw-card" style={{ padding: 12, wordBreak: 'break-word' }} dir="ltr">
                  {form.mnemonic}
                </div>
                <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                  <button type="button" className="gw-btn" onClick={handleCopy}>{t('form.page7.copy')}</button>
                  <button type="button" className="gw-btn" onClick={handleSaveFile}>{t('form.page7.saveFile')}</button>
                </div>
                {copied ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.clipboardCleared')}</p> : null}
                {saved ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.saved')}{savedPath && !savedPath.startsWith('content://') ? `: ${savedPath}` : ''}</p> : null}
                {saveError ? <p className="gw-error" role="alert">{saveError}</p> : null}
              </div>
            ) : null}

            {form.x25519Public ? (
              <div className="gw-field">
                <span className="gw-field-label">{t('form.page7.publicKeys')}</span>
                <p className="gw-hint" style={{ wordBreak: 'break-all' }}>X25519: {compactKey(form.x25519Public)}</p>
                <p className="gw-hint" style={{ wordBreak: 'break-all' }}>Ed25519: {compactKey(form.ed25519Public)}</p>
                <p className="gw-hint" style={{ wordBreak: 'break-all' }}>ML-DSA-65: {compactKey(form.mldsa65Public)}</p>
                <p className="gw-hint" style={{ wordBreak: 'break-all' }}>ML-KEM-768: {compactKey(form.mlkem768Public)}</p>
                <div style={{ display: 'flex', gap: 8, marginTop: 8 }}>
                  <button type="button" className="gw-btn" onClick={handleCopyPublics}>{t('form.page7.copy')}</button>
                  <button type="button" className="gw-btn" onClick={handleSavePublics}>{t('form.page7.saveFile')}</button>
                </div>
                {copiedPublics ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.clipboardCleared')}</p> : null}
                {savedPublics ? <p className="gw-notice gw-notice-sm" role="status">{t('form.page7.saved')}</p> : null}
                {saveError ? <p className="gw-error" role="alert">{saveError}</p> : null}
              </div>
            ) : null}
          </>
        ) : null}

        {errorFor('mnemonic') ? <p className="gw-error" role="alert">{errorFor('mnemonic')}</p> : null}

        <div className="gw-field">
          <label className="gw-field-label" htmlFor="gw-recovery">{t('form.page7.recoveryMethod')}</label>
          <select
            id="gw-recovery"
            className="gw-input"
            value={form.recoveryMethod ?? ''}
            onChange={(e) => setForm((p) => ({ ...p, recoveryMethod: (e.target.value || null) as RecoveryMethod | null }))}
          >
            <option value="">—</option>
            <option value="id_face">{t('form.page7.recovery.id_face')}</option>
            <option value="phrase">{t('form.page7.recovery.phrase')}</option>
            <option value="private_key">{t('form.page7.recovery.private_key')}</option>
            <option value="social">{t('form.page7.recovery.social')}</option>
          </select>
          {errorFor('recoveryMethod') ? <p className="gw-error" role="alert">{errorFor('recoveryMethod')}</p> : null}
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
