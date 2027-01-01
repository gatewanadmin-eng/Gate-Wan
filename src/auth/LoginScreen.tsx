import { useEffect, useState } from 'react';
import logoUrl from '../../assets/brand/gatewan_logo.jpg';
import { useI18n } from '../i18n/I18nProvider';
import { getLockStatus, verifyDeviceLock, isSimulatedBuild } from './deviceLock';

interface Props {
  onLogin: () => void;
}

export default function LoginScreen({ onLogin }: Props) {
  const { t } = useI18n();
  const [status, setStatus] = useState<'checking' | 'ready' | 'unavailable'>('checking');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    void getLockStatus().then((s) => {
      setStatus(s === 'unavailable' ? 'unavailable' : 'ready');
    });
  }, []);

  const handleLogin = async () => {
    setBusy(true);
    setError(null);
    const ok = await verifyDeviceLock();
    setBusy(false);
    if (ok) {
      onLogin();
    } else {
      setError(t('login.lockRequired'));
    }
  };

  return (
    <main className="gw-main" style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', minHeight: '100vh' }}>
      <img className="gw-logo" src={logoUrl} alt="Gate Wan" width={112} height={112} />
      <h1 className="gw-title" lang="en" dir="ltr" style={{ marginTop: 16 }}>
        Gate Wan
      </h1>
      {isSimulatedBuild() ? <p className="gw-hint">{t('sim.featureNote')}</p> : null}
      {status === 'checking' ? <p className="gw-empty" role="status">{t('common.loading')}</p> : null}
      {status === 'unavailable' ? (
        <p className="gw-error" role="alert">{t('login.enableLock')}</p>
      ) : null}
      {status === 'ready' ? (
        <button type="button" className="gw-btn gw-btn-primary" onClick={handleLogin} disabled={busy}>
          {busy ? t('common.loading') : t('login.button')}
        </button>
      ) : null}
      {error ? <p className="gw-error" role="alert">{error}</p> : null}
    </main>
  );
}
